# The dummy host's extension of chatter's Conversation (config/initializers/extensions.rb)
module ConversationExtension
  extend ActiveSupport::Concern

  included do
    scope :named_like, ->(term) { where("name LIKE ?", "%#{sanitize_sql_like(term)}%") }
  end

  def headline = group? ? name.upcase : I18n.t("appwork_chatter.conversations.direct")
end
