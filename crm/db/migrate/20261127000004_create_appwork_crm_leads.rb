class CreateAppworkCrmLeads < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_leads do |t|
      t.string :first_name, null: false
      t.string :last_name
      t.string :email
      t.string :phone
      t.string :title
      t.string :company_name
      t.string :source
      t.integer :status, null: false, default: 0
      t.text :notes
      t.references :owner, polymorphic: true
      # What the lead became (ConvertLead)
      t.references :contact, foreign_key: { to_table: :appwork_crm_contacts }
      t.references :deal, foreign_key: { to_table: :appwork_crm_deals }
      t.datetime :converted_at

      t.timestamps
    end

    add_index :appwork_crm_leads, :status
  end
end
