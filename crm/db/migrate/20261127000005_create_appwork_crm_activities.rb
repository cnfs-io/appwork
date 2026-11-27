class CreateAppworkCrmActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_activities do |t|
      # A lead, contact, company or deal
      t.references :subject, polymorphic: true, null: false
      t.integer :kind, null: false, default: 0
      t.text :body, null: false
      t.datetime :occurred_at, null: false
      t.references :author, polymorphic: true

      t.timestamps
    end

    add_index :appwork_crm_activities, %i[subject_type subject_id occurred_at]
  end
end
