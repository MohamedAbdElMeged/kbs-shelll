require "test_helper"

class ValidationMetricsTest < ActiveSupport::TestCase
  setup { @pt = problem_types(:printer) }

  def make(status, verdict, codes = [], decision: nil)
    Consultation.create!(problem_type: @pt, inputs: {}, status: status, expert_verdict: verdict, expert_decision: decision,
                         result: { "trace" => codes.map { |c| { "rule" => c } } })
  end

  test "reliability and coverage" do
    m = ValidationMetrics.new([ make("completed", "match", %w[A]), make("completed", "mismatch", %w[B C], decision: "x"),
                                make("no_conclusion", "mismatch", decision: "y") ])
    o = m.overall
    assert_equal 3, o.total
    assert_in_delta 0.5, o.reliability
    assert_in_delta 2 / 3.0, o.coverage
    assert_equal 2, o.mismatches
    assert_equal 1, o.gaps
    assert_equal [ [ "B", 1, @pt.id ], [ "C", 1, @pt.id ] ], m.mismatch_rules
  end

  test "empty set has no division by zero" do
    o = ValidationMetrics.new([]).overall
    assert_equal 0, o.total
    assert_nil o.reliability
    assert_nil o.coverage
  end

  test "unevaluated consultations are ignored and a decision is required on mismatch" do
    m = ValidationMetrics.new([ make("completed", nil) ])
    assert_equal 0, m.overall.total
    c = Consultation.new(problem_type: @pt, status: "completed", expert_verdict: "mismatch")
    assert_not c.valid?
  end
end
