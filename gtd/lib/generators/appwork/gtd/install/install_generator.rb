require "rails/generators"
require "partitia/ui/generators/helpers"

module Appwork
  module Gtd
    module Generators
      # Wires appwork-gtd into a host app (README; ADR 0008):
      #
      #   bin/rails generate appwork:gtd:install
      #
      # 1. mounts the engine at /gtd;
      # 2. checks database.yml reads partitia-support's migrations registry (gtd's tables
      #    reach the app through it, never by copying);
      # 3. config/initializers/appwork_gtd.rb, the seams (commented: the app wires them);
      # 4. the RubyUI components gtd's screens use, copied into app/components/ruby_ui by
      #    RubyUI's generator (only the missing ones; partitia:ui:install copies its own first);
      # 5. the app's Tailwind (tailwindcss-rails 4): an @import of gtd's sources
      #    (app/assets/tailwind/appwork_gtd/engine.css, through tailwindcss-rails' engines
      #    support);
      # 6. prints what is left: who the owner is, and the sign-in link with partitia-cognito
      #    (the seams).
      #
      # Idempotent: every write is guarded; a second run changes nothing.
      class InstallGenerator < Rails::Generators::Base
        include Partitia::Ui::Generators::Helpers

        source_root File.expand_path("templates", __dir__)

        MOUNT_PATH = "/gtd".freeze
        ROUTES = "config/routes.rb".freeze
        INITIALIZER = "config/initializers/appwork_gtd.rb".freeze

        # What gtd's screens render (RubyUI's names, for ruby_ui:component). None of them
        # brings Stimulus controllers.
        RUBY_UI_COMPONENTS = %w[Alert Badge Button Card Input Link NativeSelect Textarea Typography].freeze

        desc "Mount Appwork::Gtd::Engine (#{MOUNT_PATH}), write its seams' initializer, add the " \
             "RubyUI components and Tailwind sources its screens need, and print what is left."

        def mount_engine
          if file_matches?(ROUTES, /mount\s+Appwork::Gtd::Engine\b/)
            say_status :skip, "#{ROUTES} already mounts Appwork::Gtd::Engine", :yellow
          else
            route %(mount Appwork::Gtd::Engine => "#{MOUNT_PATH}")
          end
        end

        # gtd's migrations reach the app through partitia-support's registry, never by
        # copying (partitia ARCHITECTURE §5).
        def check_migrations_paths = check_migrations_registry

        def seams_initializer
          if exist?(INITIALIZER)
            say_status :identical, "#{INITIALIZER} (kept: the app's)", :blue
          else
            copy_file "appwork_gtd.rb", INITIALIZER
          end
        end

        def ruby_ui_components = add_ruby_ui_components(RUBY_UI_COMPONENTS, engine: "appwork:gtd")

        def tailwind = add_tailwind_sources("appwork_gtd", label: "appwork-gtd")

        def tailwind_build = build_tailwind

        def check_seams
          wired = exist?(INITIALIZER) && read(INITIALIZER).match?(/^\s*Appwork::Gtd\.current_owner\s*=/)
          return if wired || locked?("partitia-iam")

          left << "Whose GTD: in #{INITIALIZER}, set current_owner unless the controller's current_user is the user"
        end

        # With partitia-cognito, a signed-out visitor's card can link to its sign-in; unset, it has none
        def check_sign_in
          wired = exist?(INITIALIZER) && read(INITIALIZER).match?(/^\s*Appwork::Gtd\.sign_in_path\s*=/)
          return if wired || !locked?("partitia-cognito")

          left << "Sign-in link: in #{INITIALIZER}, set Appwork::Gtd.sign_in_path = " \
                  "->(controller) { controller.partitia_cognito.login_path }"
        end

        def print_post_install
          say ""
          say "appwork-gtd is mounted at #{MOUNT_PATH} (\"GTD\" in the shell's menu, for a signed-in user).", :green
          say "  bin/rails db:migrate  (its tables, through partitia-support's registry)"
          print_left
        end
      end
    end
  end
end
