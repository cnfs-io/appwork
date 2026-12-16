# What chatter's models need held by the database. Additive: released migrations are never
# edited.
#
# - direct_key: a direct conversation's pair of participants ("<type>:<id>|<type>:<id>",
#   sorted), unique, so two requests can't both start a DM between the same two. Existing
#   direct conversations get theirs; where a pair already has two, the oldest keeps the key.
# - A message's sender may be NULL: deleting a participant keeps what they said in others'
#   conversations (Participant's sent_messages nullify), shown as a former participant.
class AddIntegrityToAppworkChatter < ActiveRecord::Migration[8.1]
  DIRECT = 0 # Conversation kind :direct

  def up
    add_column :appwork_chatter_conversations, :direct_key, :string
    backfill_direct_keys
    add_index :appwork_chatter_conversations, :direct_key, unique: true

    change_column_null :appwork_chatter_messages, :sender_type, true
    change_column_null :appwork_chatter_messages, :sender_id, true
  end

  def down
    change_column_null :appwork_chatter_messages, :sender_id, false
    change_column_null :appwork_chatter_messages, :sender_type, false
    remove_index :appwork_chatter_conversations, :direct_key
    remove_column :appwork_chatter_conversations, :direct_key
  end

  private

  def backfill_direct_keys
    members = select_rows(<<~SQL).group_by(&:first)
      SELECT m.conversation_id, m.participant_type, m.participant_id
      FROM appwork_chatter_memberships m
      JOIN appwork_chatter_conversations c ON c.id = m.conversation_id
      WHERE c.kind = #{DIRECT}
      ORDER BY m.conversation_id
    SQL
    taken = {}
    members.each do |conversation_id, rows|
      next unless rows.size == 2

      key = rows.map { |_, type, id| "#{type}:#{id}" }.sort.join("|")
      next if taken[key]

      taken[key] = true
      update("UPDATE appwork_chatter_conversations SET direct_key = #{quote(key)} WHERE id = #{Integer(conversation_id)}")
    end
  end
end
