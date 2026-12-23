# Validation (Lecture 4): compares the system's conclusions with the expert's decisions.
#   reliability = correct conclusions / cases with a conclusion
#   coverage    = cases with a conclusion / evaluated cases (no_conclusion cases are knowledge gaps)
class ValidationMetrics
  Stats = Struct.new(:total, :concluded, :matches, :mismatches, :gaps, keyword_init: true) do
    def reliability = concluded.zero? ? nil : matches.to_f / concluded
    def coverage = total.zero? ? nil : concluded.to_f / total
  end

  def initialize(consultations)
    @cases = consultations.select(&:evaluated?)
  end

  attr_reader :cases

  def overall = stats(@cases)

  def by_problem_type
    @cases.group_by(&:problem_type).sort_by { |pt, _| pt.name }.map { |pt, list| [ pt, stats(list) ] }
  end

  # [[rule code, mismatched cases that fired it], ...] most frequent first.
  def mismatch_rules
    @cases.select { |c| c.expert_verdict == "mismatch" }
          .flat_map { |c| c.fired_rule_codes.map { |code| [ c.problem_type_id, code ] } }
          .tally.map { |(pt_id, code), n| [ code, n, pt_id ] }.sort_by { |code, n, _| [ -n, code ] }
  end

  private

  def stats(list)
    concluded = list.select { |c| c.status == "completed" }
    Stats.new(total: list.size, concluded: concluded.size,
              matches: concluded.count { |c| c.expert_verdict == "match" },
              mismatches: list.count { |c| c.expert_verdict == "mismatch" },
              gaps: list.size - concluded.size)
  end
end
