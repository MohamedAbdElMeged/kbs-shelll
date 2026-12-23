class Conclusion < ApplicationRecord
  KINDS = %w[diagnosis action assert ask].freeze

  belongs_to :rule

  validates :kind, inclusion: { in: KINDS }
  validates :text, presence: true, if: -> { %w[diagnosis action].include?(kind) }
  validates :field_key, presence: true, if: -> { %w[assert ask].include?(kind) }
  validates :value, presence: true, if: -> { kind == "assert" }
end
