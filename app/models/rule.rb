class Rule < ApplicationRecord
  SOURCES = %w[manual document].freeze
  STATUSES = %w[draft approved].freeze

  belongs_to :problem_type
  belongs_to :document, optional: true
  has_many :conditions, -> { order(:id) }, dependent: :destroy
  has_many :conclusions, -> { order(:id) }, dependent: :destroy

  accepts_nested_attributes_for :conditions, allow_destroy: true, reject_if: :all_blank
  accepts_nested_attributes_for :conclusions, allow_destroy: true, reject_if: :all_blank

  validates :code, presence: true, uniqueness: { scope: :problem_type_id }
  validates :source, inclusion: { in: SOURCES }
  validates :status, inclusion: { in: STATUSES }

  validate :needs_conditions_and_conclusions

  scope :approved, -> { where(status: "approved") }
  scope :draft, -> { where(status: "draft") }

  def approved? = status == "approved"

  private

  def needs_conditions_and_conclusions
    errors.add(:conditions, :empty) if conditions.reject(&:marked_for_destruction?).empty?
    errors.add(:conclusions, :empty) if conclusions.reject(&:marked_for_destruction?).empty?
  end
end
