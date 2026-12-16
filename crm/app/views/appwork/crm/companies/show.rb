module Appwork
  module Crm
    module Views
      module Companies
        class Show < Base
          def initialize(company:, contacts:, deals:, activities:, tasks:, owners:)
            @company = company
            @contacts = contacts
            @deals = deals
            @activities = activities
            @tasks = tasks
            @owners = owners
          end

          def view_template
            crm_header(@company.name, description: @company.industry) do
              Link(href: appwork_crm.edit_company_path(@company), variant: :outline) { t("appwork_crm.edit") }
              delete_button(appwork_crm.company_path(@company), confirm: t("appwork_crm.confirm_delete", name: @company.name))
            end

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "space-y-6 lg:col-span-2") do
                details({
                  t("appwork_crm.columns.website") => @company.website.presence && -> { a(href: website_url, class: "hover:underline", rel: "noopener", target: "_blank") { @company.website } },
                  t("appwork_crm.columns.phone") => @company.phone,
                  t("appwork_crm.columns.industry") => @company.industry,
                  t("appwork_crm.columns.owner") => @company.owner_label,
                  t("appwork_crm.columns.address") => @company.address,
                  t("appwork_crm.columns.notes") => @company.notes
                }, record: @company)
                render ActivityFeed.new(subject: @company, activities: @activities)
                record_history(@company)
              end
              div(class: "space-y-6") do
                render TaskCard.new(subject: @company, tasks: @tasks, owners: @owners)
                contacts_card
                render DealList.new(deals: @deals, new_deal_path: appwork_crm.new_deal_path(company_id: @company.id))
              end
            end
          end

          private

          def section = :companies

          def page_title = @company.name

          def website_url = @company.website.match?(%r{\Ahttps?://}i) ? @company.website : "https://#{@company.website}"

          def contacts_card
            Card(id: "company_contacts") do
              CardHeader(class: "flex-row items-center justify-between space-y-0") do
                CardTitle(class: "text-base") { t("appwork_crm.contacts.title") }
                Link(href: appwork_crm.new_contact_path(company_id: @company.id), variant: :ghost, size: :sm) { t("appwork_crm.add") }
              end
              CardContent do
                if @contacts.empty?
                  p(class: "text-sm text-muted-foreground") { t("appwork_crm.contacts.empty") }
                else
                  ul(class: "space-y-2 text-sm") do
                    @contacts.each do |contact|
                      li do
                        a(href: appwork_crm.contact_path(contact), class: "font-medium hover:underline") { contact.name }
                        span(class: "text-muted-foreground") { " · #{contact.title}" } if contact.title.present?
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end
