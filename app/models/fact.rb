class Fact < ApplicationRecord
  belongs_to :organization
  belongs_to :document, optional: true

  validates :subject, :relation, :object, presence: true
  validates :source, inclusion: { in: Rule::SOURCES }
  validates :status, inclusion: { in: Rule::STATUSES }

  scope :approved, -> { where(status: "approved") }
  scope :draft, -> { where(status: "draft") }
end
