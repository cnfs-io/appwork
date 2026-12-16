require "rails/generators"
require "partitia/ui/generators/helpers"

module Appwork
  module Chatter
    module Generators
      # Wires appwork-chatter into a host app (README; ADR 0008):
      #
      #   bin/rails generate appwork:chatter:install
      #
      # 1. mounts the engine at /chatter;
      # 2. checks database.yml reads partitia-support's migrations registry (chatter's tables
      #    reach the app through it, never by copying);
      # 3. config/initializers/appwork_chatter.rb, the seams (commented: the app wires them);
      # 4. the RubyUI components chatter's screens use, copied into app/components/ruby_ui by
      #    RubyUI's generator (only the missing ones; partitia:ui:install copies its own first);
      # 5. the app's Tailwind (tailwindcss-rails 4): an @import of chatter's sources
      #    (app/assets/tailwind/appwork_chatter/engine.css, through tailwindcss-rails' engines
      #    support);
      # 6. prints what is left: the seams, participants, Turbo for live delivery.
      #
      # Idempotent: every write is guarded; a second run changes nothing.
      class InstallGenerator < Rails::Generators::Base
        include Partitia::Ui::Generators::Helpers

        source_root File.expand_path("templates", __dir__)

        MOUNT_PATH = "/chatter".freeze
        ROUTES = "config/routes.rb".freeze
        INITIALIZER = "config/initializers/appwork_chatter.rb".freeze

        # What chatter's screens render (RubyUI's names, for ruby_ui:component). None of them
        # brings Stimulus controllers.
        RUBY_UI_COMPONENTS = %w[Badge Button Card Input Link NativeSelect Typography].freeze

        desc "Mount Appwork::Chatter::Engine (#{MOUNT_PATH}), write its seams' initializer, add the " \
             "RubyUI components and Tailwind sources its screens need, and print what is left."

        def mount_engine
          if file_matches?(ROUTES, /mount\s+Appwork::Chatter::Engine\b/)
            say_status :skip, "#{ROUTES} already mounts Appwork::Chatter::Engine", :yellow
          else
            route %(mount Appwork::Chatter::Engine => "#{MOUNT_PATH}")
          end
        end

        # Chatter's migrations reach the app through partitia-support's registry, never by
        # copying (partitia ARCHITECTURE §5).
        def check_migrations_paths = check_migrations_registry

        def seams_initializer
          if exist?(INITIALIZER)
            say_status :identical, "#{INITIALIZER} (kept: the app's)", :blue
          else
            copy_file "appwork_chatter.rb", INITIALIZER
          end
        end

        def ruby_ui_components = add_ruby_ui_components(RUBY_UI_COMPONENTS, engine: "appwork:chatter")

        def tailwind = add_tailwind_sources("appwork_chatter", label: "appwork-chatter")

        def tailwind_build = build_tailwind

        def check_turbo
          return if locked?("turbo-rails") || !exist?("Gemfile.lock")

          left << "Live delivery: new messages reach open conversations over Turbo Streams (turbo-rails, " \
                  "Action Cable). Without it they show on the next load: bundle add turbo-rails && bin/rails turbo:install"
        end

        def check_seams
          wired = exist?(INITIALIZER) && read(INITIALIZER).match?(/^\s*Appwork::Chatter\.participant_candidates\s*=/)
          return if wired

          left << "Who chats: in #{INITIALIZER}, include Appwork::Chatter::Participant in each model that chats, " \
                  "and set participant_candidates (and current_participant, unless current_user is the participant)"
        end

        def print_post_install
          say ""
          say "appwork-chatter is mounted at #{MOUNT_PATH} (\"Messages\" in the shell's menu, for a signed-in participant).", :green
          say "  bin/rails db:migrate  (its tables, through partitia-support's registry)"
          print_left
        end
      end
    end
  end
end
