# The dummy as a host extending crm (support D9): a prefixed, nullable column on crm's
# contacts, and a host table that belongs to crm's records
class AddHostExtensionToAppworkCrm < ActiveRecord::Migration[8.1]
  def change
    add_column :appwork_crm_contacts, :lgat_referral_source, :string

    create_table :enrollments do |t|
      t.references :contact, null: false, foreign_key: { to_table: :appwork_crm_contacts }
      t.references :deal, foreign_key: { to_table: :appwork_crm_deals }
      t.string :program, null: false

      t.timestamps
    end
  end
end
