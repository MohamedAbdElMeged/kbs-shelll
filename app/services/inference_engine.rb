# Forward-chaining inference engine (Lecture 4, slide 6).
# It knows nothing about any organization: fields, rules and facts are data.
class InferenceEngine
  Result = Struct.new(:status, :missing_fields, :diagnoses, :actions, :asks, :trace, :memory, keyword_init: true)

  OPERATORS = %w[eq not_eq in not_in present blank is_a].freeze
  TRUE_VALUES = %w[1 true yes on].freeze

  # Builds the engine from the database for one problem type.
  def self.for(problem_type, inputs)
    new(
      fields: problem_type.fields.to_a,
      rules: problem_type.rules.approved.includes(:conditions, :conclusions).order(:code).to_a,
      facts: problem_type.organization.facts.approved.to_a,
      inputs: inputs
    )
  end

  def initialize(fields:, rules:, facts:, inputs:)
    @fields = fields
    @rules = rules
    @facts = facts
    @memory = normalize(inputs || {}) # working memory
  end

  def run
    missing = validate
    return result("invalid", missing_fields: missing) if missing.any?

    fired = []
    loop do
      changed = false
      @rules.each do |rule|
        next if fired.include?(rule)            # each rule fires once (refraction)
        next unless rule.conditions.all? { |c| evaluate(c) }

        fired << rule
        changed = true
        record(rule)
        rule.conclusions.each { |c| apply(rule, c) }
      end
      break unless changed                      # stop when a full pass fires nothing new
    end

    status =
      if @asks.any? then "awaiting_input"
      elsif fired.empty? then "no_conclusion"   # knowledge gap: escalate to the expert
      else "completed"
      end
    result(status)
  end

  private

  # Required fields are the validation rules (V1, V2).
  def validate
    @diagnoses = []
    @actions = []
    @asks = []
    @trace = []
    @fields.select { |f| f.required && !f.derived && blank?(@memory[f.key]) }.map(&:key)
  end

  def evaluate(condition)
    actual = @memory[condition.field_key]
    expected = condition.value.to_s

    case condition.operator
    when "eq"      then actual.to_s == expected
    when "not_eq"  then actual.to_s != expected
    when "in"      then list(expected).include?(actual.to_s)
    when "not_in"  then !list(expected).include?(actual.to_s)
    when "present" then !blank?(actual)
    when "blank"   then blank?(actual)
    when "is_a"    then is_a?(actual.to_s, expected)
    else raise ArgumentError, "Unknown operator: #{condition.operator}"
    end
  end

  # Semantic network lookup with inheritance (Lecture 4, slide 8):
  # شركة is_a ربحية, and if ربحية is_a منشأة then شركة is_a منشأة too.
  def is_a?(subject, category, seen = [])
    return false if subject.empty? || seen.include?(subject)
    return true if subject == category

    seen << subject
    @facts
      .select { |f| f.relation == "is_a" && f.subject == subject }
      .any? { |f| is_a?(f.object, category, seen) }
  end

  def apply(rule, conclusion)
    case conclusion.kind
    when "assert"
      @memory[conclusion.field_key] = conclusion.value  # chaining: new fact in working memory
    when "diagnosis"
      @diagnoses << { rule: rule.code, text: conclusion.text }
    when "action"
      @actions << { rule: rule.code, text: conclusion.text }
    when "ask"
      @asks << { field: conclusion.field_key, rule: rule.code, why: rule.description } if blank?(@memory[conclusion.field_key])
    end
  end

  # Explanation facility, "How" (Lecture 4, slide 16).
  def record(rule)
    @trace << {
      rule: rule.code,
      description: rule.description,
      source: rule.respond_to?(:source) ? rule.source : nil,
      conditions: rule.conditions.map do |c|
        { field: c.field_key, operator: c.operator, expected: c.value, actual: @memory[c.field_key] }
      end
    }
  end

  def result(status, missing_fields: [])
    Result.new(status: status, missing_fields: missing_fields, diagnoses: @diagnoses, actions: @actions,
               asks: @asks, trace: @trace, memory: @memory)
  end

  def normalize(inputs)
    types = @fields.to_h { |f| [f.key, f.data_type] }
    inputs.to_h.each_with_object({}) do |(key, value), memo|
      key = key.to_s
      value = value.to_s.strip
      next if value.empty?
      value = TRUE_VALUES.include?(value.downcase).to_s if types[key] == "boolean"
      memo[key] = value
    end
  end

  def list(value) = value.split(",").map(&:strip)
  def blank?(value) = value.nil? || value.to_s.strip.empty?
end
