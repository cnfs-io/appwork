module Appwork
  module Gtd
    module Views
      module Owners
        # A visitor gtd can't place (signed out, or the host's seam says no one): the host's
        # sign-in when it gives one (401)
        class Missing < Partitia::Ui::View
          def initialize(sign_in_path: nil)
            @sign_in_path = sign_in_path
          end

          def view_template
            Card(class: "max-w-md") do
              CardHeader do
                CardTitle { t("appwork_gtd.owners.missing.title") }
                CardDescription { t("appwork_gtd.owners.missing.description") }
              end
              if @sign_in_path
                CardFooter do
                  # The host's sign-in may leave for an identity provider: no Turbo
                  Link(href: @sign_in_path, variant: :primary, data: { turbo: "false" }) { t("appwork_gtd.owners.missing.sign_in") }
                end
              end
            end
          end

          private

          def page_title = t("appwork_gtd.navigation.gtd")
        end
      end
    end
  end
end
