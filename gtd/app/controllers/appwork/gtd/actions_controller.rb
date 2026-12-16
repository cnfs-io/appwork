module Appwork
  module Gtd
    class ActionsController < ApplicationController
      # params[:action] is Rails' own (the controller action): an Action's form posts as this
      PARAM_KEY = :gtd_action

      partitia_rate_limit :appwork_gtd_capture, only: :create
      before_action :set_action, except: :create

      # Capture (the inbox's box: a title, into the inbox) or a project's next action
      def create
        action = owned(Action).new(action_params.with_defaults(status: "inbox"))
        if action.save
          back_to inbox_path, notice: t("appwork_gtd.flash.captured", title: action.title)
        else
          back_to inbox_path, alert: action.errors.full_messages.to_sentence
        end
      end

      def show
        render Views::Actions::Show.new(action: @action, contexts: contexts, projects: active_projects, counts: { inbox: inbox_count })
      end

      def edit
        render form(@action)
      end

      def update
        if @action.update(action_params)
          redirect_to @action, notice: t("appwork_gtd.flash.saved", title: @action.title), status: :see_other
        else
          render form(@action), status: :unprocessable_content
        end
      end

      def destroy
        return unless destroy_or_refuse(@action, back: @action, title: @action.title)

        back_to inbox_path, notice: t("appwork_gtd.flash.deleted", title: @action.title)
      end

      def complete
        @action.update!(status: :done)
        back_to next_actions_path, notice: t("appwork_gtd.flash.completed", title: @action.title)
      end

      # Back to a next action (from done, or from someday)
      def reopen
        @action.update!(status: :next)
        back_to next_actions_path, notice: t("appwork_gtd.flash.reopened", title: @action.title)
      end

      # An inbox item to its outcome (Clarify); then on to the next inbox item, if any
      def clarify
        result = Clarify.call(action: @action, as: params[:as], **params.permit(*Clarify::ATTRIBUTES).to_h.symbolize_keys)
        return redirect_to(@action, alert: result.error, status: :see_other) unless result.success?

        following = owned(Action).in_status(:inbox).recent.first
        redirect_to following || inbox_path, notice: t("appwork_gtd.flash.clarified.#{params[:as]}"), status: :see_other
      end

      private

      def set_action
        @action = owned(Action).find(params[:id])
      end

      def action_params
        params.expect(PARAM_KEY => %i[title notes status project_id context_id waiting_for start_on due_on])
      end

      def form(action) = Views::Actions::Form.new(action: action, contexts: contexts, projects: active_projects, counts: { inbox: inbox_count })
    end
  end
end
