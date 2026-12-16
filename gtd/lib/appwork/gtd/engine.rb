require "partitia/support"
require "partitia/ui"

module Appwork
  module Gtd
    # gtd ships no layout, no JavaScript and no Tailwind build (ADR 0008): its screens render
    # in the host's layout and the host's Tailwind compiles its classes
    # (app/assets/tailwind/appwork_gtd/engine.css, imported by appwork:gtd:install).
    class Engine < ::Rails::Engine
      isolate_namespace Appwork::Gtd
      include Partitia::Support::Engine

      # Screens are Phlex classes under app/views/appwork/gtd (Appwork::Gtd::Views)
      initializer "appwork_gtd.views" do
        Rails.autoloaders.main.push_dir(root.join("app/views/appwork/gtd"), namespace: Appwork::Gtd::Views)
      end

      # The navigation contract (ADR 0008 §4): "GTD" in the shell's main menu, for whoever is
      # signed in; gtd's own lists are tabs on its screens
      initializer "appwork_gtd.navigation" do
        Partitia::Support.navigation.add(
          :main, :gtd,
          context: %i[default tenant],
          label: "appwork_gtd.navigation.gtd",
          path: ->(view) { view.appwork_gtd.root_path },
          icon: "list",
          order: 40,
          visible_if: ->(view) { Partitia::Support.actor_for(view).present? }
        )
      end
    end
  end
end
