class RepairRequest < ApplicationRecord
  enum :category, { plumbing: 0, electrical: 1, furniture: 2, network: 3, other: 4 },
       default: :other, validate: true
  enum :priority, { low: 0, normal: 1, urgent: 2 }, default: :normal, validate: true
  enum :status, { open: 0, in_progress: 1, resolved: 2, cancelled: 3 },
       default: :open, validate: true

  belongs_to :requester, class_name: "User", inverse_of: :repair_requests
  belongs_to :assignee, class_name: "User", optional: true, inverse_of: :assigned_requests
  has_many :repair_updates, inverse_of: :repair_request, dependent: :destroy

  validates :title, presence: true, length: { maximum: 120 }
  validates :room, presence: true, length: { maximum: 50 }
  validates :description, presence: true, length: { maximum: 2000 }

  validate :assignee_must_be_staff

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  private

  def assignee_must_be_staff
    return if assignee.nil?

    errors.add(:assignee, "must be a staff member") unless assignee.staff?
  end
end
