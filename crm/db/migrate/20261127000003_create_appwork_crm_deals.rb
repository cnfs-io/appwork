class CreateAppworkCrmDeals < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_deals do |t|
      t.string :name, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false, default: 0
      t.integer :stage, null: false, default: 0
      t.date :expected_close_on
      t.datetime :closed_at
      t.text :notes
      t.references :contact, foreign_key: { to_table: :appwork_crm_contacts }
      t.references :company, foreign_key: { to_table: :appwork_crm_companies }
      t.references :owner, polymorphic: true

      t.timestamps
    end

    add_index :appwork_crm_deals, :stage
  end
end
