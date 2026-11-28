class CreateAppworkGtdContexts < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_gtd_contexts do |t|
      t.string :name, null: false
      t.integer :position, null: false, default: 0
      t.references :owner, polymorphic: true, null: false

      t.timestamps
    end

    add_index :appwork_gtd_contexts, %i[owner_type owner_id name], unique: true, name: "index_appwork_gtd_contexts_on_owner_and_name"
  end
end
