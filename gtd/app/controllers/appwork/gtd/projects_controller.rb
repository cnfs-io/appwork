module Appwork
  module Gtd
    class ProjectsController < ApplicationController
      before_action :set_project, except: %i[index new create]

      def index
        status = params[:status].presence_in(Project.statuses.keys) || "active"
        projects = owned(Project).where(status: status).ordered.to_a
        next_counts = owned(Action).next_up.where(project_id: projects.map(&:id)).group(:project_id).count
        render Views::Projects::Index.new(projects: projects, next_counts: next_counts, status: status, counts: { inbox: inbox_count })
      end

      def show
        render Views::Projects::Show.new(project: @project, actions: @project.actions.includes(:context).by_due.to_a,
                                         contexts: contexts, counts: { inbox: inbox_count })
      end

      def new
        render form(owned(Project).new)
      end

      def create
        @project = owned(Project).new(project_params)
        return redirect_to(@project, notice: t("appwork_gtd.flash.saved", title: @project.name), status: :see_other) if @project.save

        render form(@project), status: :unprocessable_content
      end

      def edit
        render form(@project)
      end

      def update
        return redirect_to(@project, notice: t("appwork_gtd.flash.saved", title: @project.name), status: :see_other) if @project.update(project_params)

        render form(@project), status: :unprocessable_content
      end

      def destroy
        return unless destroy_or_refuse(@project, back: @project, title: @project.name)

        redirect_to projects_path, notice: t("appwork_gtd.flash.deleted", title: @project.name), status: :see_other
      end

      private

      def set_project
        @project = owned(Project).find(params[:id])
      end

      def project_params
        params.expect(project: %i[name outcome status])
      end

      def form(project) = Views::Projects::Form.new(project: project, counts: { inbox: inbox_count })
    end
  end
end
