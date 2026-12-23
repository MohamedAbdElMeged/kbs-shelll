class Consultation < ApplicationRecord
  VERDICTS = %w[match mismatch].freeze

  belongs_to :problem_type

  validates :expert_verdict, inclusion: { in: VERDICTS }, allow_nil: true
  validates :expert_decision, presence: true, if: :decision_required?

  scope :evaluated, -> { where.not(expert_verdict: nil) }
  scope :not_evaluated, -> { where(expert_verdict: nil) }

  # Runs the engine on all inputs so far; called again after the user answers an "ask".
  def evaluate!
    r = InferenceEngine.for(problem_type, inputs || {}).run
    update!(status: r.status, result: r.to_h.except(:memory).merge(memory: r.memory))
    r
  end

  def evaluated? = expert_verdict.present?
  def validatable? = status.in?(%w[completed no_conclusion])
  def fired_rule_codes = ((result || {})["trace"] || []).map { |t| t["rule"] }.uniq

  private

  def decision_required? = expert_verdict == "mismatch" || (expert_verdict.present? && status == "no_conclusion")
end
