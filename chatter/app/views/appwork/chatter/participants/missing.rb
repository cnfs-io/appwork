module Appwork
  module Chatter
    module Views
      module Participants
        # A visitor chatter can't place (signed out, or the host's seam says no one): what
        # Messages needs, and the host's sign-in when it gives one (401)
        class Missing < Partitia::Ui::View
          def initialize(sign_in_path: nil)
            @sign_in_path = sign_in_path
          end

          def view_template
            Card(class: "max-w-md") do
              CardHeader do
                CardTitle { t("appwork_chatter.participants.missing.title") }
                CardDescription { t("appwork_chatter.participants.missing.description") }
              end
              if @sign_in_path
                CardFooter do
                  # The host's sign-in may leave for an identity provider: no Turbo
                  Link(href: @sign_in_path, variant: :primary, data: { turbo: "false" }) { t("appwork_chatter.participants.missing.sign_in") }
                end
              end
            end
          end

          private

          def page_title = t("appwork_chatter.navigation.messages")
        end
      end
    end
  end
end
