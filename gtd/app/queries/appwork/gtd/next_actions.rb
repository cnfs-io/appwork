module Appwork
  module Gtd
    # An owner's next actions (not deferred), grouped by context in the owner's order, those
    # with no context last; optionally one context only
    class NextActions
      Group = Data.define(:context, :actions)

      def initialize(owner, context_id: nil)
        @owner = owner
        @context_id = context_id.presence
      end

      def groups
        actions = scope.includes(:project, :context).by_due.to_a
        by_context = actions.group_by(&:context)
        contexts = Context.owned_by(@owner).ordered.to_a
        contexts = contexts.select { |context| context.id.to_s == @context_id.to_s } if @context_id

        groups = contexts.filter_map { |context| Group.new(context: context, actions: by_context[context]) if by_context[context] }
        groups << Group.new(context: nil, actions: by_context[nil]) if by_context[nil] && !@context_id
        groups
      end

      def count = scope.count

      def deferred_count = Action.owned_by(@owner).deferred.count

      private

      def scope
        scope = Action.owned_by(@owner).next_up
        @context_id ? scope.where(context_id: @context_id) : scope
      end
    end
  end
end
