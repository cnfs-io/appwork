# The dummy host's extension of crm's Contact (config/initializers/extensions.rb): its
# enrollments, which keep a contact from being deleted, and its referral source column
module ContactExtension
  extend ActiveSupport::Concern

  included do
    has_many :enrollments, inverse_of: :contact, dependent: :restrict_with_error
    scope :enrolled, -> { where(id: Enrollment.select(:contact_id)) }
    before_save { self.lgat_referral_source = lgat_referral_source.presence&.strip }
  end

  def enrolled? = enrollments.exists?
end
