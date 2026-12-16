module Appwork
  module Gtd
    # The owner's contexts: added, renamed, reordered (position) and removed on one screen
    class ContextsController < ApplicationController
      def index
        render Views::Contexts::Index.new(contexts: contexts, action_counts: owned(Action).open.group(:context_id).count,
                                          context: owned(Context).new, counts: { inbox: inbox_count })
      end

      def create
        context = owned(Context).new(context_params.with_defaults(position: owned(Context).maximum(:position).to_i + 1))
        flash_for(context.save, context, :added)
      end

      def update
        context = owned(Context).find(params[:id])
        flash_for(context.update(context_params), context, :saved)
      end

      # Its actions keep going, with no context
      def destroy
        context = owned(Context).find(params[:id])
        return unless destroy_or_refuse(context, back: contexts_path, title: context.name)

        redirect_to contexts_path, notice: t("appwork_gtd.flash.deleted", title: context.name), status: :see_other
      end

      private

      def context_params
        params.expect(context: %i[name position])
      end

      def flash_for(ok, context, key)
        flash = ok ? { notice: t("appwork_gtd.flash.#{key}", title: context.name) } : { alert: context.errors.full_messages.to_sentence }
        redirect_to contexts_path, status: :see_other, **flash
      end
    end
  end
end
