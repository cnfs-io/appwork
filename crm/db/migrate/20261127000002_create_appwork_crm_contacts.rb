class CreateAppworkCrmContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_contacts do |t|
      t.string :first_name, null: false
      t.string :last_name
      t.string :email
      t.string :phone
      t.string :title
      t.text :notes
      # Nullable in both modes: an individual-based CRM leaves it empty
      t.references :company, foreign_key: { to_table: :appwork_crm_companies }
      t.references :owner, polymorphic: true

      t.timestamps
    end

    add_index :appwork_crm_contacts, :email
    add_index :appwork_crm_contacts, %i[last_name first_name]
  end
end
