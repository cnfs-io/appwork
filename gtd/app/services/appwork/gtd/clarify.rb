module Appwork
  module Gtd
    # Clarifies an inbox item, the GTD way: what is it, and what is the next step?
    #
    #   next     — an action to do (context, project, start and due days optional)
    #   waiting  — someone else's to do (waiting_for: who)
    #   someday  — maybe later
    #   done     — took less than two minutes: done now
    #   project  — more than one step: a project (the item's title its name, its notes the
    #              outcome), and the item, with its context and days, its first next action,
    #              so the project starts with a step and isn't stalled
    #   trash    — not actionable: deleted
    #
    #   result = Clarify.call(action:, as: "next", context_id: 3)
    #   result.success? # => true; result.record is the action, or the project
    class Clarify
      OUTCOMES = %w[next waiting someday done project trash].freeze
      ATTRIBUTES = %i[context_id project_id waiting_for start_on due_on].freeze
      # What each outcome keeps of the attributes given
      KEEPS = {
        "next" => ATTRIBUTES,
        "waiting" => %i[waiting_for project_id context_id due_on],
        "someday" => %i[project_id context_id],
        "done" => %i[project_id context_id]
      }.freeze

      Result = Data.define(:record, :error) do
        def success? = error.nil?
      end

      def self.call(...) = new(...).call

      def initialize(action:, as:, **attributes)
        @action = action
        @as = as.to_s
        @attributes = attributes.slice(*ATTRIBUTES).transform_values(&:presence)
      end

      def call
        return failure(I18n.t("appwork_gtd.clarify.unknown")) unless OUTCOMES.include?(@as)

        result = case @as
        when "project" then to_project
        when "trash" then trash
        else to_status
        end
        announce(result) if result.success?
        result
      end

      private

      def failure(error) = Result.new(record: @action, error: error)

      # gtd.action.clarified (Rails.event), once every transaction around it commits
      def announce(result)
        payload = { id: @action.id, outcome: @as }
        payload[:project_id] = result.record.id if @as == "project"
        ActiveRecord.after_all_transactions_commit { Rails.event.notify(Action.event_name(:clarified), **payload) }
      end

      def to_status
        attributes = @attributes.slice(*KEEPS.fetch(@as))
        return failure(I18n.t("appwork_gtd.clarify.waiting_for")) if @as == "waiting" && attributes[:waiting_for].blank?

        if @action.update(attributes.merge(status: @as))
          Result.new(record: @action, error: nil)
        else
          failure(@action.errors.full_messages.to_sentence)
        end
      end

      def to_project
        project = nil
        # The engine's own connection (ApplicationRecord's): under partitia-tenanted the
        # engine's tables are in the tenant's database, not ActiveRecord::Base's
        ApplicationRecord.transaction do
          project = Project.create!(name: @action.title, outcome: @action.notes, owner: @action.owner, from_action: true)
          @action.update!(@attributes.slice(:context_id, :start_on, :due_on).compact.merge(status: "next", project: project))
        end
        Result.new(record: project, error: nil)
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotSaved => e
        failure(error_for(e))
      end

      def trash
        @action.destroy!
        Result.new(record: nil, error: nil)
      rescue ActiveRecord::RecordNotDestroyed, ActiveRecord::InvalidForeignKey => e
        failure(error_for(e))
      end

      # Why it failed: the record's errors (a host's before_destroy may say why), else "in use"
      def error_for(error)
        record = error.respond_to?(:record) ? error.record : @action
        record.errors.full_messages.to_sentence.presence || I18n.t("appwork_gtd.flash.in_use")
      end
    end
  end
end
