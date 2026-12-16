require "rails/generators"
require "partitia/ui/generators/helpers"

module Appwork
  module Crm
    module Generators
      # Wires appwork-crm into a host app (README; ADR 0008):
      #
      #   bin/rails generate appwork:crm:install
      #
      # 1. mounts the engine at /crm;
      # 2. checks database.yml reads partitia-support's migrations registry (crm's tables
      #    reach the app through it, never by copying);
      # 3. config/initializers/appwork_crm.rb, the seams (commented: the app wires them);
      # 4. the RubyUI components crm's screens use, copied into app/components/ruby_ui by
      #    RubyUI's generator (only the missing ones; partitia:ui:install copies its own first);
      # 5. the app's Tailwind (tailwindcss-rails 4): an @import of crm's sources
      #    (app/assets/tailwind/appwork_crm/engine.css, through tailwindcss-rails' engines
      #    support);
      # 6. prints what is left: the seams (who owns records), the mode, the default pipeline
      #    (appwork:crm:seed_stages).
      #
      # Idempotent: every write is guarded; a second run changes nothing.
      class InstallGenerator < Rails::Generators::Base
        include Partitia::Ui::Generators::Helpers

        source_root File.expand_path("templates", __dir__)

        MOUNT_PATH = "/crm".freeze
        ROUTES = "config/routes.rb".freeze
        INITIALIZER = "config/initializers/appwork_crm.rb".freeze

        # What crm's screens render (RubyUI's names, for ruby_ui:component). None of them
        # brings Stimulus controllers.
        RUBY_UI_COMPONENTS = %w[Alert Badge Button Card Input Link NativeSelect Table Textarea Typography].freeze

        desc "Mount Appwork::Crm::Engine (#{MOUNT_PATH}), write its seams' initializer, add the " \
             "RubyUI components and Tailwind sources its screens need, and print what is left."

        def mount_engine
          if file_matches?(ROUTES, /mount\s+Appwork::Crm::Engine\b/)
            say_status :skip, "#{ROUTES} already mounts Appwork::Crm::Engine", :yellow
          else
            route %(mount Appwork::Crm::Engine => "#{MOUNT_PATH}")
          end
        end

        # crm's migrations reach the app through partitia-support's registry, never by
        # copying (partitia ARCHITECTURE §5).
        def check_migrations_paths = check_migrations_registry

        def seams_initializer
          if exist?(INITIALIZER)
            say_status :identical, "#{INITIALIZER} (kept: the app's)", :blue
          else
            copy_file "appwork_crm.rb", INITIALIZER
          end
        end

        def ruby_ui_components = add_ruby_ui_components(RUBY_UI_COMPONENTS, engine: "appwork:crm")

        def tailwind = add_tailwind_sources("appwork_crm", label: "appwork-crm")

        def tailwind_build = build_tailwind

        def check_seams
          wired = exist?(INITIALIZER) && read(INITIALIZER).match?(/^\s*Appwork::Crm\.(current_owner|owner_candidates)\s*=/)
          return if wired

          left << "Who works the CRM: in #{INITIALIZER}, set owner_candidates (whom records may be assigned to), " \
                  "and current_owner unless the controller's current_user is the user"
        end

        def print_post_install
          say ""
          say "appwork-crm is mounted at #{MOUNT_PATH} (\"CRM\" in the shell's menu, for a signed-in user).", :green
          say "  Mode: company (B2B) by default; APPWORK_CRM_MODE=individual (or config/appwork_crm.yml) for B2C"
          say "  bin/rails db:migrate  (its tables, through partitia-support's registry)"
          say "  bin/rails appwork:crm:seed_stages  (the default pipeline, once: Qualification, Proposal, Negotiation, Won, Lost; " \
              "edit it under CRM > Pipeline). A tenanted app (partitia-tenanted): each new tenant gets it when provisioned; " \
              "the task seeds tenants that already exist"
          print_left
        end
      end
    end
  end
end
