class Field < ApplicationRecord
  DATA_TYPES = %w[text number select boolean].freeze

  belongs_to :problem_type

  validates :key, presence: true, uniqueness: { scope: :problem_type_id },
                  format: { with: /\A[a-z][a-z0-9_]*\z/, message: :invalid_key }
  validates :label, presence: true
  validates :data_type, inclusion: { in: DATA_TYPES }

  # Rules whose conditions or conclusions refer to a field key (used to warn before renaming/deleting).
  def rules_using(field_key = key)
    ids = Condition.where(field_key: field_key).select(:rule_id)
    ids2 = Conclusion.where(field_key: field_key).select(:rule_id)
    problem_type.rules.where(id: ids).or(problem_type.rules.where(id: ids2)).order(:code)
  end

  # options are stored one per line, e.g. "success\nwarning"
  def option_list = options.to_s.lines.map(&:strip).reject(&:empty?)
end
