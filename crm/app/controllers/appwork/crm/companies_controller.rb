module Appwork
  module Crm
    class CompaniesController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create
      before_action :require_companies
      before_action :set_company, except: %i[index new create]

      def index
        list = list_for(Lists::Companies, Company.includes(:owner))
        companies = list.records.to_a
        render Views::Companies::Index.new(companies: companies, contact_counts: Contact.where(company: companies).group(:company_id).count, list: list)
      end

      def show
        render Views::Companies::Show.new(company: @company, contacts: @company.contacts.by_name.to_a,
                                          deals: @company.deals.includes(:stage).recent.to_a, activities: @company.activities.includes(:author).to_a,
                                          tasks: open_tasks(@company), owners: assignee_options)
      end

      def new
        render form(Company.new)
      end

      def create
        @company = Company.new(company_params.merge(owner: chosen_owner(current_owner)))
        return saved(@company, :created) if @company.save

        render form(@company), status: :unprocessable_content
      end

      def edit
        render form(@company)
      end

      def update
        return saved(@company, :updated) if @company.update(company_params.merge(owner: chosen_owner(@company.owner)))

        render form(@company), status: :unprocessable_content
      end

      def destroy
        destroy_record(@company, to: companies_path, back: @company, notice: t("appwork_crm.flash.deleted", name: @company.to_s))
      end

      private

      def set_company
        @company = Company.find(params[:id])
      end

      def company_params
        params.expect(company: [ *%i[name website industry phone address notes], *host_fields(Company) ])
      end

      def form(company) = Views::Companies::Form.new(company: company, owners: owner_options)
    end
  end
end
