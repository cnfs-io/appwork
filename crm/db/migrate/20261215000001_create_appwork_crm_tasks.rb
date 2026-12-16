# Follow-ups: Appwork::Crm::Task
class CreateAppworkCrmTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_tasks do |t|
      t.string :title, null: false
      t.text :notes
      t.date :due_on
      t.integer :status, null: false, default: 0
      t.datetime :completed_at
      # A lead, contact, company or deal; none for a task that stands alone
      t.references :subject, polymorphic: true
      # Host models, like owner
      t.references :assignee, polymorphic: true, index: false
      t.references :creator, polymorphic: true
      t.references :updater, polymorphic: true

      t.timestamps
    end

    # My tasks: an assignee's by status and due day
    add_index :appwork_crm_tasks, %i[assignee_type assignee_id status due_on], name: "index_appwork_crm_tasks_on_assignee_status_due"
  end
end
