# What the models already check, held by the database too (a race or a bulk insert passes a
# validation): a stage name once, whatever its case; a contact's email once (normalized:
# stripped, lowercased); and the indexes the board, dashboard and lists sort and filter deals
# by. Additive: released migrations are never edited.
class AddIntegrityIndexesToAppworkCrm < ActiveRecord::Migration[8.1]
  def up
    rename_duplicate_stages
    normalize_contact_emails
    refuse_duplicate_contact_emails

    add_index :appwork_crm_stages, "lower(name)", unique: true, name: "index_appwork_crm_stages_on_lower_name"

    remove_index :appwork_crm_contacts, :email
    add_index :appwork_crm_contacts, :email, unique: true

    add_index :appwork_crm_deals, :closed_at
    add_index :appwork_crm_deals, :expected_close_on
  end

  def down
    remove_index :appwork_crm_deals, :expected_close_on
    remove_index :appwork_crm_deals, :closed_at
    remove_index :appwork_crm_contacts, :email
    add_index :appwork_crm_contacts, :email
    remove_index :appwork_crm_stages, name: "index_appwork_crm_stages_on_lower_name"
  end

  private

  # A name taken twice keeps its first stage's; each later one becomes "<name> (2)", "(3)"…
  def rename_duplicate_stages
    rows = select_rows("SELECT id, name FROM appwork_crm_stages ORDER BY id")
    taken = rows.map { |_, name| name.downcase }.tally
    seen = Hash.new(0)
    rows.each do |id, name|
      key = name.downcase
      next if (seen[key] += 1) == 1

      n = seen[key]
      n += 1 while taken.key?("#{key} (#{n})")
      taken["#{key} (#{n})"] = 1
      update("UPDATE appwork_crm_stages SET name = #{quote("#{name} (#{n})")} WHERE id = #{Integer(id)}")
    end
  end

  # As Contact's normalizes :email stores it: stripped and lowercased, blank as NULL
  def normalize_contact_emails
    update("UPDATE appwork_crm_contacts SET email = LOWER(TRIM(email)) WHERE email IS NOT NULL")
    update("UPDATE appwork_crm_contacts SET email = NULL WHERE email = ''")
  end

  # Two contacts with one email are a merge only a person can make: stop, and say which
  def refuse_duplicate_contact_emails
    duplicates = select_values("SELECT email FROM appwork_crm_contacts WHERE email IS NOT NULL GROUP BY email HAVING COUNT(*) > 1")
    return if duplicates.empty?

    raise ActiveRecord::MigrationError, "appwork-crm: contacts share these emails; merge or change them, then migrate again: " \
                                        "#{duplicates.join(', ')}"
  end
end
