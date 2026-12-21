class RepairUpdate < ApplicationRecord
  belongs_to :repair_request, inverse_of: :repair_updates
  belongs_to :author, class_name: "User", inverse_of: :repair_updates

  validates :body, presence: true, length: { maximum: 2000 }

  validate :author_must_be_staff

  scope :chronological, -> { order(created_at: :asc, id: :asc) }

  private

  def author_must_be_staff
    return if author.nil?

    errors.add(:author, "must be a staff member") unless author.staff?
  end
end
