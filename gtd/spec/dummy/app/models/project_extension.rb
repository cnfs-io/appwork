# The dummy host's extension of gtd's Project (config/initializers/extensions.rb): a pinned
# project (the host's rule) can't be deleted
module ProjectExtension
  extend ActiveSupport::Concern

  included do
    scope :pinned, -> { where("name LIKE ?", "Pinned:%") }
    before_destroy :keep_pinned, prepend: true
  end

  def pinned? = name.to_s.start_with?("Pinned:")

  private

  def keep_pinned
    return unless pinned?

    errors.add(:base, "it is pinned")
    throw :abort
  end
end
