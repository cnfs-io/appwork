class CreateAppworkGtdProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_gtd_projects do |t|
      t.string :name, null: false
      t.text :outcome
      t.integer :status, null: false, default: 0
      t.datetime :completed_at
      t.references :owner, polymorphic: true, null: false

      t.timestamps
    end

    add_index :appwork_gtd_projects, %i[owner_type owner_id status]
  end
end
