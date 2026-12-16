require "partitia/support"
require "partitia/ui"

module Appwork
  module Crm
    # crm ships no layout, no JavaScript and no Tailwind build (ADR 0008): its screens render
    # in the host's layout and the host's Tailwind compiles its classes
    # (app/assets/tailwind/appwork_crm/engine.css, imported by appwork:crm:install).
    class Engine < ::Rails::Engine
      isolate_namespace Appwork::Crm
      include Partitia::Support::Engine

      # Screens are Phlex classes under app/views/appwork/crm (Appwork::Crm::Views)
      initializer "appwork_crm.views" do
        Rails.autoloaders.main.push_dir(root.join("app/views/appwork/crm"), namespace: Appwork::Crm::Views)
      end

      # Under partitia-tenanted, every tenant provisioned gets the default pipeline (a new
      # tenant's database has no stages, and a deal needs one). Not the platform's own
      # database: no one works a CRM there.
      config.after_initialize do
        next unless defined?(Partitia::Tenanted) && Partitia::Tenanted.respond_to?(:after_provision)

        hooks = Partitia::Tenanted.after_provision
        hooks << Appwork::Crm::SEED_TENANT_PIPELINE unless hooks.include?(Appwork::Crm::SEED_TENANT_PIPELINE)
      end

      # The navigation contract (ADR 0008 §4): "CRM" in the shell's main menu, for whoever is
      # signed in; crm's own sections are tabs on its screens
      initializer "appwork_crm.navigation" do
        Partitia::Support.navigation.add(
          :main, :crm,
          context: %i[default tenant],
          label: "appwork_crm.navigation.crm",
          path: ->(view) { view.appwork_crm.root_path },
          icon: "users",
          order: 30,
          visible_if: ->(view) { Partitia::Support.actor_for(view).present? }
        )
      end
    end
  end
end
