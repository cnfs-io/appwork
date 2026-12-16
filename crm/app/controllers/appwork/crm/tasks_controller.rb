module Appwork
  module Crm
    # "My tasks" (the signed-in user's), and the tasks card on each record: quick add, start,
    # mark done, reopen and delete, each landing back where it was asked (return_to, a path in
    # this app), else on the task's record, else on My tasks
    class TasksController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create
      before_action :set_task, only: %i[update destroy]

      def index
        done = params[:view] == "done"
        my_tasks = MyTasks.new(assignee: current_owner)
        render Views::Tasks::Index.new(groups: (done ? nil : my_tasks.groups), done: (done ? my_tasks.done : nil),
                                       owners: assignee_options, subjects: subject_options)
      end

      def create
        task = Task.new(task_params.merge(subject: chosen_subject, assignee: chosen_owner(current_owner, param: :assignee_gid)))
        if task.save
          back(task, notice: t("appwork_crm.tasks.flash.created", name: task.title))
        else
          back(task, alert: task.errors.full_messages.to_sentence)
        end
      end

      # Any of title, notes, due_on, status (start: in_progress, mark done: done, reopen: todo)
      # and the assignee
      def update
        attrs = optional_params(:task, %i[title notes due_on status])
        attrs[:assignee] = chosen_owner(@task.assignee, param: :assignee_gid) if params.key?(:assignee_gid)
        if @task.update(attrs)
          back(@task, notice: t("appwork_crm.tasks.flash.#{status_notice(attrs)}", name: @task.title))
        else
          back(@task, alert: @task.errors.full_messages.to_sentence)
        end
      end

      def destroy
        destination = url_from(params[:return_to]) || @task.subject || tasks_path
        destroy_record(@task, to: destination, back: destination, notice: t("appwork_crm.tasks.flash.deleted", name: @task.title))
      end

      private

      def set_task
        @task = Task.find(params[:id])
      end

      def task_params = params.expect(task: %i[title notes due_on])

      # The record the task is about (subject_gid: a GlobalID of a lead, contact, company or
      # deal; anything else is refused), or none
      def chosen_subject
        gid = params[:subject_gid].presence or return
        GlobalID::Locator.locate(gid, only: Task::SUBJECT_TYPES.map(&:constantize)) or raise ActiveRecord::RecordNotFound
      end

      def status_notice(attrs)
        return :updated unless attrs.key?(:status)

        { "done" => :completed, "todo" => :reopened, "in_progress" => :started }.fetch(@task.status, :updated)
      end

      def back(task, **flash)
        redirect_to url_from(params[:return_to]) || task.subject || tasks_path, status: :see_other, **flash
      end

      # The records My tasks' quick add can attach a task to, by kind
      def subject_options
        options = { leads: Lead.active.by_name, contacts: Contact.by_name }
        options[:companies] = Company.by_name if Appwork::Crm.companies?
        options.merge(deals: Deal.open.order(:name)).transform_values(&:to_a)
      end
    end
  end
end
