module Appwork
  module Crm
    # first_name (required) and last_name, for a lead or a contact
    module PersonName
      extend ActiveSupport::Concern

      included do
        validates :first_name, presence: true
        validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

        scope :by_name, -> { order(:last_name, :first_name) }
        scope :search, lambda { |q|
          next all if q.blank?

          term = "%#{sanitize_sql_like(q.strip.downcase)}%"
          where("LOWER(first_name) LIKE :t OR LOWER(last_name) LIKE :t OR LOWER(email) LIKE :t", t: term)
        }
      end

      def name = [ first_name, last_name ].compact_blank.join(" ")

      def to_s = name
    end
  end
end
