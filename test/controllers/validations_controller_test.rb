require "test_helper"

class ValidationsControllerTest < ActionDispatch::IntegrationTest
  test "validation page renders empty and with evaluated cases; evaluate saves verdict" do
    org = organizations(:acme)
    get organization_validation_url(org)
    assert_response :success
    assert_select "p", text: "—"
    get validations_url
    assert_response :success

    c = Consultation.create!(problem_type: problem_types(:printer), inputs: {}, status: "completed", result: { "trace" => [ { "rule" => "ZZ", "conditions" => [] } ] })
    patch evaluate_consultation_url(c), params: { consultation: { expert_verdict: "mismatch", expert_decision: "" } }
    assert_response :unprocessable_content
    patch evaluate_consultation_url(c), params: { consultation: { expert_verdict: "mismatch", expert_decision: "حل آخر" } }
    assert_redirected_to consultation_url(c)
    get organization_validation_url(org)
    assert_select "span.code", text: "ZZ"
    get consultations_url(evaluation: "evaluated")
    assert_response :success
    get consultation_url(c)
    assert_response :success
  end
end
