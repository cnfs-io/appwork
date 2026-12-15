module Appwork
  module Crm
    class ContactsController < ApplicationController
      before_action :set_contact, except: %i[index new create]

      def index
        contacts = Contact.search(params[:q]).includes(:company, :owner).by_name
        render Views::Contacts::Index.new(contacts: contacts.to_a, q: params[:q])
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
        @contact.destroy!
        redirect_to contacts_path, notice: t("appwork_crm.flash.deleted", name: @contact.to_s), status: :see_other
      end

      private

      def set_contact
        @contact = Contact.find(params[:id])
      end

      def contact_params
        permitted = %i[first_name last_name email phone title notes]
        permitted << :company_id if Appwork::Crm.companies?
        params.expect(contact: permitted)
      end

      def form(contact)
        companies = Appwork::Crm.companies? ? Company.by_name.to_a : []
        Views::Contacts::Form.new(contact: contact, owners: owner_options, companies: companies)
      end
    end
  end
end
