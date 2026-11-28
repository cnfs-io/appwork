class CreateAppworkGtdActions < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_gtd_actions do |t|
      t.string :title, null: false
      t.text :notes
      # inbox until clarified; then next, waiting, someday or done
      t.integer :status, null: false, default: 0
      t.references :project, foreign_key: { to_table: :appwork_gtd_projects }
      t.references :context, foreign_key: { to_table: :appwork_gtd_contexts }
      t.string :waiting_for
      t.datetime :waiting_since
      # Hidden from next actions until this day (the tickler)
      t.date :start_on
      t.date :due_on
      t.datetime :completed_at
      t.references :owner, polymorphic: true, null: false

      t.timestamps
    end

    add_index :appwork_gtd_actions, %i[owner_type owner_id status]
  end
end
