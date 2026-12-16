module Appwork
  module Crm
    class LeadsController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create
      partitia_rate_limit :appwork_crm_convert, only: :convert
      before_action :set_lead, except: %i[index new create]

      def index
        list = list_for(Lists::Leads, Lead.includes(:owner))
        render Views::Leads::Index.new(leads: list.records.to_a, list: list)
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
        destroy_record(@lead, to: leads_path, back: @lead, notice: t("appwork_crm.flash.deleted", name: @lead.to_s))
      end

      # Lead -> contact (and company, in company mode) and, when a deal name is given, a deal
      def convert
        result = ConvertLead.call(lead: @lead, owner: current_owner, deal: optional_params(:deal, %i[name amount]))
        if result.success?
          redirect_to result.deal || result.contact, notice: converted_notice(result), status: :see_other
        else
          redirect_to @lead, alert: result.error, status: :see_other
        end
      end

      private

      def set_lead
        @lead = Lead.find(params[:id])
      end

      def lead_params
        params.expect(lead: [ *%i[first_name last_name email phone title company_name source status notes], *host_fields(Lead) ])
      end

      # Says so when the lead's email already belonged to a contact, and which
      def converted_notice(result)
        return t("appwork_crm.flash.converted", name: @lead.to_s) unless result.contact_reused?

        t("appwork_crm.flash.converted_reused", name: @lead.to_s, contact: result.contact.to_s, email: result.contact.email)
      end

      def form(lead) = Views::Leads::Form.new(lead: lead, owners: owner_options)
    end
  end
end
