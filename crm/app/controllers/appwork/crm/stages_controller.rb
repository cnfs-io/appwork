module Appwork
  module Crm
    # The pipeline (the "Pipeline" tab): its stages in order, added, renamed, given another
    # kind, moved up or down and deleted, each a plain form that lands back on the list
    class StagesController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create
      before_action :set_stage, except: %i[index create]

      def index
        render index_view(Stage.new(kind: :open))
      end

      def create
        stage = Stage.new(stage_params)
        return redirect_to(stages_path, notice: t("appwork_crm.flash.created", name: stage.name), status: :see_other) if stage.save

        render index_view(stage), status: :unprocessable_content
      end

      def update
        if @stage.update(stage_params)
          redirect_to stages_path, notice: t("appwork_crm.flash.updated", name: @stage.name), status: :see_other
        else
          redirect_to stages_path, alert: @stage.errors.full_messages.to_sentence, status: :see_other
        end
      end

      # params[:direction]: up or down
      def move
        @stage.move!(params[:direction])
        redirect_to stages_path, status: :see_other
      end

      # Refused (with the reason) while a deal is at the stage, or for the last open or won one
      def destroy
        if @stage.destroy
          redirect_to stages_path, notice: t("appwork_crm.flash.deleted", name: @stage.name), status: :see_other
        else
          redirect_to stages_path, alert: @stage.errors.full_messages.to_sentence, status: :see_other
        end
      end

      private

      def set_stage
        @stage = Stage.find(params[:id])
      end

      def stage_params
        params.expect(stage: %i[name kind])
      end

      def index_view(new_stage)
        Views::Stages::Index.new(stages: Stage.ordered.to_a, deal_counts: Deal.group(:stage_id).count, new_stage: new_stage)
      end
    end
  end
end
