require "rails/generators"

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
        source_root File.expand_path("templates", __dir__)

        MOUNT_PATH = "/gtd".freeze
        ROUTES = "config/routes.rb".freeze
        DATABASE_YML = "config/database.yml".freeze
        REGISTRY = "Partitia::Support.migrations_paths".freeze
        INITIALIZER = "config/initializers/appwork_gtd.rb".freeze

        # What gtd's screens render (RubyUI's names, for ruby_ui:component). None of them
        # brings Stimulus controllers.
        RUBY_UI_COMPONENTS = %w[Alert Badge Button Card Input Link NativeSelect Textarea Typography].freeze

        TAILWIND_ENTRY = "app/assets/tailwind/application.css".freeze # tailwindcss-rails 4
        SOURCES_IMPORT = %(@import "../builds/tailwind/appwork_gtd";).freeze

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
        def check_migrations_paths
          if file_matches?(DATABASE_YML, /#{Regexp.escape(REGISTRY)}/)
            say_status :ok, "#{DATABASE_YML} reads #{REGISTRY}", :blue
          else
            say_status :missing, "#{DATABASE_YML} does not read #{REGISTRY}", :yellow
            left << "bin/rails generate partitia:support:install  (points database.yml at the engines' migrations)"
          end
        end

        def seams_initializer
          if exist?(INITIALIZER)
            say_status :identical, "#{INITIALIZER} (kept: the app's)", :blue
          else
            copy_file "appwork_gtd.rb", INITIALIZER
          end
        end

        def ruby_ui_components
          unless exist?("config/initializers/ruby_ui.rb")
            left << "RubyUI: bin/rails generate partitia:ui:install, then this generator again (it adds " \
                    "#{RUBY_UI_COMPONENTS.join(', ')} to app/components/ruby_ui)"
            return
          end

          missing = RUBY_UI_COMPONENTS.reject { |name| exist?("app/components/ruby_ui/#{name.underscore}") }
          if missing.empty?
            say_status :identical, "app/components/ruby_ui (#{RUBY_UI_COMPONENTS.join(', ')})", :blue
          else
            generate_ruby_ui_components(missing)
          end
        end

        def tailwind
          return tailwind_sources(TAILWIND_ENTRY) if exist?(TAILWIND_ENTRY)

          left << "Tailwind: gtd's screens need the app's (tailwindcss-rails, as partitia-ui's do); " \
                  "then this generator again (it adds gtd's sources)"
        end

        def tailwind_build
          return unless exist?(TAILWIND_ENTRY) && exist?("bin/rails") && locked?("tailwindcss-rails")

          rails_command "tailwindcss:build", abort_on_failure: false
        end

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
          return if left.empty?

          say "Left to do:", :yellow
          left.each { |item| say "  - #{item}", :yellow }
        end

        private

        def left = @left ||= []

        def exist?(rel) = File.exist?(File.join(destination_root, rel))

        def read(rel) = File.read(File.join(destination_root, rel))

        def file_matches?(rel, pattern) = exist?(rel) && read(rel).match?(pattern)

        def locked?(gem_name) = file_matches?("Gemfile.lock", /^\s{4}#{Regexp.escape(gem_name)}\s/)

        # RubyUI's way: its generator copies each component's source into the app
        # (app/components/ruby_ui/<name>/). It writes under Rails.root, so it runs only when
        # that is where this generator writes (always, from bin/rails generate).
        def generate_ruby_ui_components(names)
          unless File.expand_path(destination_root) == Rails.root.to_s
            raise Thor::Error, "appwork:gtd:install: ruby_ui:component writes into Rails.root, not #{destination_root}"
          end

          require "generators/ruby_ui/component_generator"
          Rails::Generators.invoke("ruby_ui:component", names, behavior: :invoke)
        end

        def tailwind_sources(entry)
          return say_status(:identical, "#{entry} (gtd's sources)", :blue) if read(entry).include?(SOURCES_IMPORT)

          line = "\n/* appwork-gtd's classes (tailwindcss-rails writes this file from its engine.css) */\n#{SOURCES_IMPORT}\n"
          if read(entry).match?(/^@import\s+["']tailwindcss["'];?\s*$/)
            insert_into_file entry, line, after: /^@import\s+["']tailwindcss["'];?\s*$/
          else
            prepend_to_file entry, "#{line.lstrip}\n"
          end
        end
      end
    end
  end
end
