class User < ApplicationRecord
  enum :role, { student: 0, staff: 1 }, default: :student, validate: true

  has_many :repair_requests,
           class_name: "RepairRequest",
           foreign_key: :requester_id,
           inverse_of: :requester,
           dependent: :restrict_with_exception
  has_many :assigned_requests,
           class_name: "RepairRequest",
           foreign_key: :assignee_id,
           inverse_of: :assignee,
           dependent: :nullify
  has_many :repair_updates,
           foreign_key: :author_id,
           inverse_of: :author,
           dependent: :restrict_with_exception

  before_validation :normalize_email

  validates :name, presence: true, length: { maximum: 100 }
  validates :email,
            presence: true,
            length: { maximum: 254 },
            format: { with: URI::MailTo::EMAIL_REGEXP },
            uniqueness: { case_sensitive: false }
  validates :role, presence: true

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end
end
