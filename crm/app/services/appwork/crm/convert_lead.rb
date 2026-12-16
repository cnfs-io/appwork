module Appwork
  module Crm
    # Converts a lead into a contact and, when asked, a deal; in company mode the contact
    # joins the company named on the lead (found by name, then by the lead's email domain
    # against a company's website, else made). A contact that already has the lead's email is
    # reused, as it is (its company too, if it has one), not made again. One transaction: all
    # of it or none. The lead keeps its activity and points at what it became.
    #
    #   result = ConvertLead.call(lead:, owner:, deal: { name: "Pilot", amount: 5000 })
    #   result.success? # => true; result.contact, result.deal, result.company
    #   result.contact_reused? # => true when the contact already existed
    class ConvertLead
      Result = Data.define(:lead, :contact, :company, :deal, :error, :contact_reused) do
        def success? = error.nil?
        def contact_reused? = contact_reused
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
          existing = existing_contact
          company = existing&.company || find_or_create_company
          contact = existing || Contact.create!(contact_attributes.merge(company: company, owner: @owner))
          deal = create_deal(contact, company)
          @lead.update!(status: :converted, contact: contact, deal: deal, converted_at: Time.current)
          Result.new(lead: @lead, contact: contact, company: company, deal: deal, error: nil, contact_reused: existing.present?)
        end
      rescue ActiveRecord::RecordNotUnique
        # Another request made the contact between the lookup and the insert: once more, reusing it
        raise if @retried

        @retried = true
        retry
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved => e
        failure(e.record.errors.full_messages.to_sentence.presence || e.message)
      end

      private

      def failure(error) = Result.new(lead: @lead, contact: nil, company: nil, deal: nil, error: error, contact_reused: false)

      # The contact with the lead's email (Contact normalizes it, and the lookup, the same way)
      def existing_contact
        Contact.find_by(email: @lead.email) if @lead.email.present?
      end

      def contact_attributes = @lead.slice(:first_name, :last_name, :email, :phone, :title, :notes)

      def find_or_create_company
        return unless Appwork::Crm.companies?

        name = @lead.company_name.to_s.strip
        (Company.where("LOWER(name) = ?", name.downcase).first if name.present?) ||
          company_by_domain ||
          (Company.create!(name: name, owner: @owner) if name.present?)
      end

      # The company whose website's host is the lead's email domain (www. aside)
      def company_by_domain
        domain = @lead.email.to_s.split("@", 2).second.to_s.strip.downcase
        return if domain.blank?

        Company.where("LOWER(website) LIKE ?", "%#{Company.sanitize_sql_like(domain)}%")
               .find { |company| website_host(company.website) == domain }
      end

      def website_host(website)
        url = website.to_s.strip.downcase
        url = "http://#{url}" unless url.match?(%r{\A[a-z][a-z0-9+.-]*://})
        URI.parse(url).host&.delete_prefix("www.")
      rescue URI::InvalidURIError
        nil
      end

      def create_deal(contact, company)
        return if @deal_attrs[:name].blank?

        Deal.create!(name: @deal_attrs[:name], amount: @deal_attrs[:amount] || 0, contact: contact, company: company, owner: @owner)
      end
    end
  end
end
