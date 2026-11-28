module Appwork
  module Gtd
    # The lists GTD works from: the inbox (capture and clarify), next actions by context,
    # waiting for, someday/maybe, and done
    class ListsController < ApplicationController
      def inbox
        render Views::Lists::Inbox.new(actions: owned(Action).in_status(:inbox).recent.to_a, counts: counts)
      end

      def next_actions
        query = NextActions.new(current_owner, context_id: params[:context_id])
        render Views::Lists::NextActions.new(groups: query.groups, deferred_count: query.deferred_count,
                                             contexts: contexts, context_id: params[:context_id].presence&.to_i, counts: counts)
      end

      def waiting
        render Views::Lists::Waiting.new(actions: owned(Action).in_status(:waiting).includes(:project).order(:waiting_since).to_a, counts: counts)
      end

      def someday
        render Views::Lists::Someday.new(actions: owned(Action).in_status(:someday).includes(:project).recent.to_a,
                                         projects: owned(Project).someday.ordered.to_a, counts: counts)
      end

      def done
        render Views::Lists::Done.new(actions: owned(Action).in_status(:done).includes(:project).order(completed_at: :desc).limit(100).to_a, counts: counts)
      end

      private

      def counts = { inbox: inbox_count }
    end
  end
end
