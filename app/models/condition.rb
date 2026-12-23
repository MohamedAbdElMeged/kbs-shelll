class Condition < ApplicationRecord
  belongs_to :rule

  validates :field_key, presence: true
  validates :operator, inclusion: { in: InferenceEngine::OPERATORS }
  validates :value, presence: true, unless: -> { %w[present blank].include?(operator) }
end
