module Appwork
  module Crm
    class ContactsController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create
      before_action :set_contact, except: %i[index new create]

      def index
        list = list_for(Lists::Contacts, Contact.includes(:company, :owner))
        render Views::Contacts::Index.new(contacts: list.records.to_a, list: list)
      end

      def show
        render Views::Contacts::Show.new(contact: @contact, deals: @contact.deals.includes(:stage).recent.to_a,
                                         activities: @contact.activities.includes(:author).to_a,
                                         tasks: open_tasks(@contact), owners: assignee_options)
      end

      def new
        render form(Contact.new(company_id: params[:company_id]))
      end

      def create
        @contact = Contact.new(contact_params.merge(owner: chosen_owner(current_owner)))
        return saved(@contact, :created) if @contact.save

        render form(@contact), status: :unprocessable_content
      end

      def edit
        render form(@contact)
      end

      def update
        return saved(@contact, :updated) if @contact.update(contact_params.merge(owner: chosen_owner(@contact.owner)))

        render form(@contact), status: :unprocessable_content
      end

      def destroy
        destroy_record(@contact, to: contacts_path, back: @contact, notice: t("appwork_crm.flash.deleted", name: @contact.to_s))
      end

      private

      def set_contact
        @contact = Contact.find(params[:id])
      end

      def contact_params
        permitted = %i[first_name last_name email phone title notes]
        permitted << :company_id if Appwork::Crm.companies?
        params.expect(contact: permitted + host_fields(Contact))
      end

      def form(contact)
        companies = Appwork::Crm.companies? ? Company.by_name.to_a : []
        Views::Contacts::Form.new(contact: contact, owners: owner_options, companies: companies)
      end
    end
  end
end
