class ProblemType < ApplicationRecord
  belongs_to :organization
  has_many :fields, dependent: :destroy
  has_many :rules, dependent: :destroy
  has_many :consultations, dependent: :destroy

  validates :name, presence: true

  # Fields the user enters; derived fields are set by the rules (assert).
  def input_fields = fields.reject(&:derived).sort_by(&:id)
end
