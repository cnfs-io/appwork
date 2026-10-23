require "partitia/support"
require "partitia/ui"

module Appwork
  module Chatter
    # chatter ships no layout, no JavaScript and no Tailwind build (ADR 0008): its screens
    # render in the host's layout, the host's Tailwind compiles its classes
    # (app/assets/tailwind/appwork_chatter/engine.css, imported by appwork:chatter:install),
    # and live delivery uses the host's Turbo (turbo-rails, which a Rails 8 app has).
    class Engine < ::Rails::Engine
      isolate_namespace Appwork::Chatter
      Partitia::Support.plugins << self

      # Screens are Phlex classes under app/views/appwork/chatter (Appwork::Chatter::Views)
      initializer "appwork_chatter.views" do
        Rails.autoloaders.main.push_dir(root.join("app/views/appwork/chatter"), namespace: Appwork::Chatter::Views)
      end

      # The navigation contract (ADR 0008 §4): "Messages" in the shell's main menu, for
      # whoever is a participant (signed in)
      initializer "appwork_chatter.navigation" do
        Partitia::Support.navigation.add(
          :main, :messages,
          context: %i[default tenant],
          label: "appwork_chatter.navigation.messages",
          path: ->(view) { view.appwork_chatter.root_path },
          icon: "message",
          order: 20,
          visible_if: ->(view) { Appwork::Chatter.participant_for(view).present? }
        )
      end
    end
  end
end
