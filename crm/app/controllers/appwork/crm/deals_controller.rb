module Appwork
  module Crm
    class DealsController < ApplicationController
      before_action :set_deal, except: %i[index new create]

      def index
        stages = Stage.ordered.to_a
        stage = stages.find { |s| s.id.to_s == params[:stage].to_s }
        deals = Deal.includes(:stage, :contact, :company, :owner).recent
        deals = stage ? deals.where(stage: stage) : deals.open
        render Views::Deals::Index.new(deals: deals.to_a, stages: stages, stage: stage)
      end

      def show
        render Views::Deals::Show.new(deal: @deal, stages: Stage.ordered.to_a, activities: @deal.activities.includes(:author).to_a,
                                     tasks: open_tasks(@deal), owners: assignee_options)
      end

      def new
        render form(Deal.new(contact_id: params[:contact_id], company_id: params[:company_id], stage: Stage.initial))
      end

      def create
        @deal = Deal.new(deal_params.merge(owner: chosen_owner(current_owner)))
        return saved(@deal, :created) if @deal.save

        render form(@deal), status: :unprocessable_content
      end

      def edit
        render form(@deal)
      end

      def update
        return saved(@deal, :updated) if @deal.update(deal_params.merge(owner: chosen_owner(@deal.owner)))

        render form(@deal), status: :unprocessable_content
      end

      # Move the deal to another stage (the stage buttons on its screen: stage_id)
      def stage
        if @deal.update(stage: Stage.find_by(id: params[:stage_id]))
          redirect_to @deal, notice: t("appwork_crm.flash.stage", stage: @deal.stage.name), status: :see_other
        else
          redirect_to @deal, alert: @deal.errors.full_messages.to_sentence, status: :see_other
        end
      end

      def destroy
        @deal.destroy!
        redirect_to deals_path, notice: t("appwork_crm.flash.deleted", name: @deal.to_s), status: :see_other
      end

      private

      def set_deal
        @deal = Deal.find(params[:id])
      end

      def deal_params
        permitted = %i[name amount stage_id expected_close_on contact_id notes]
        permitted << :company_id if Appwork::Crm.companies?
        params.expect(deal: permitted)
      end

      def form(deal)
        Views::Deals::Form.new(deal: deal, owners: owner_options, stages: Stage.ordered.to_a, contacts: Contact.by_name.to_a,
                               companies: Appwork::Crm.companies? ? Company.by_name.to_a : [])
      end
    end
  end
end
