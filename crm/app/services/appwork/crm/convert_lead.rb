module Appwork
  module Crm
    # Converts a lead into a contact and, when asked, a deal; in company mode the contact
    # joins the company named on the lead (found by name, else made). One transaction: all of
    # it or none. The lead keeps its activity and points at what it became.
    #
    #   result = ConvertLead.call(lead:, owner:, deal: { name: "Pilot", amount: 5000 })
    #   result.success? # => true; result.contact, result.deal, result.company
    class ConvertLead
      Result = Data.define(:lead, :contact, :company, :deal, :error) do
        def success? = error.nil?
      end

      def self.call(...) = new(...).call

      # deal: { name:, amount: } or nil (no deal); a blank name means no deal
      def initialize(lead:, owner: nil, deal: nil)
        @lead = lead
        @owner = owner || lead.owner
        @deal_attrs = deal.to_h.symbolize_keys.compact_blank
      end

      def call
        return failure(I18n.t("appwork_crm.leads.convert.not_convertible")) unless @lead.convertible?

        # The engine's own connection (ApplicationRecord's): under partitia-tenanted the
        # engine's tables are in the tenant's database, not ActiveRecord::Base's
        ApplicationRecord.transaction do
          company = find_or_create_company
          contact = Contact.create!(contact_attributes.merge(company: company, owner: @owner))
          deal = create_deal(contact, company)
          @lead.update!(status: :converted, contact: contact, deal: deal, converted_at: Time.current)
          Result.new(lead: @lead, contact: contact, company: company, deal: deal, error: nil)
        end
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved => e
        failure(e.record.errors.full_messages.to_sentence.presence || e.message)
      end

      private

      def failure(error) = Result.new(lead: @lead, contact: nil, company: nil, deal: nil, error: error)

      def contact_attributes = @lead.slice(:first_name, :last_name, :email, :phone, :title, :notes)

      def find_or_create_company
        return unless Appwork::Crm.companies? && @lead.company_name.present?

        Company.where("LOWER(name) = ?", @lead.company_name.strip.downcase).first ||
          Company.create!(name: @lead.company_name.strip, owner: @owner)
      end

      def create_deal(contact, company)
        return if @deal_attrs[:name].blank?

        Deal.create!(name: @deal_attrs[:name], amount: @deal_attrs[:amount] || 0, contact: contact, company: company, owner: @owner)
      end
    end
  end
end
