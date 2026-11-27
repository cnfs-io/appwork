class CreateAppworkCrmCompanies < ActiveRecord::Migration[8.1]
  def change
    create_table :appwork_crm_companies do |t|
      t.string :name, null: false
      t.string :website
      t.string :industry
      t.string :phone
      t.text :address
      t.text :notes
      t.references :owner, polymorphic: true

      t.timestamps
    end

    add_index :appwork_crm_companies, :name
  end
end
