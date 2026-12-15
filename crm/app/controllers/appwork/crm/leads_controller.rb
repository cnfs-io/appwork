module Appwork
  module Crm
    class LeadsController < ApplicationController
      before_action :set_lead, except: %i[index new create]

      def index
        status = params[:status].presence_in(Lead.statuses.keys)
        leads = Lead.search(params[:q]).includes(:owner).recent
        leads = status ? leads.where(status: status) : leads.active
        render Views::Leads::Index.new(leads: leads.to_a, status: status, q: params[:q])
      end

      def show
        render Views::Leads::Show.new(lead: @lead, activities: @lead.activities.includes(:author).to_a,
                                     tasks: open_tasks(@lead), owners: assignee_options)
      end

      def new
        render form(Lead.new(status: :open))
      end

      def create
        @lead = Lead.new(lead_params.merge(owner: chosen_owner(current_owner)))
        return saved(@lead, :created) if @lead.save

        render form(@lead), status: :unprocessable_content
      end

      def edit
        render form(@lead)
      end

      def update
        return saved(@lead, :updated) if @lead.update(lead_params.merge(owner: chosen_owner(@lead.owner)))

        render form(@lead), status: :unprocessable_content
      end

      def destroy
        @lead.destroy!
        redirect_to leads_path, notice: t("appwork_crm.flash.deleted", name: @lead.to_s), status: :see_other
      end

      # Lead -> contact (and company, in company mode) and, when a deal name is given, a deal
      def convert
        result = ConvertLead.call(lead: @lead, owner: current_owner, deal: params.fetch(:deal, {}).permit(:name, :amount))
        if result.success?
          redirect_to result.deal || result.contact, notice: t("appwork_crm.flash.converted", name: @lead.to_s), status: :see_other
        else
          redirect_to @lead, alert: result.error, status: :see_other
        end
      end

      private

      def set_lead
        @lead = Lead.find(params[:id])
      end

      def lead_params
        params.expect(lead: %i[first_name last_name email phone title company_name source status notes])
      end

      def form(lead) = Views::Leads::Form.new(lead: lead, owners: owner_options)
    end
  end
end
