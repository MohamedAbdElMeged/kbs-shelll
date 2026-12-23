require "test_helper"

# The live-demo scenario: a brand new organization built from the UI only, with rule chaining.
class DemoFromZeroTest < ActionDispatch::IntegrationTest
  test "new organization, fields, fact, two chained rules, consultation fires both" do
    post organizations_url, params: { organization: { name: "مستشفى تجريبي", description: "x" } }
    org = Organization.find_by!(name: "مستشفى تجريبي")
    follow_redirect!
    assert_response :success

    post organization_problem_types_url(org), params: { problem_type: { name: "ارتفاع الحرارة" } }
    pt = org.problem_types.first

    { "temp" => %w[درجة_الحرارة number 1 0], "ward" => %w[القسم select 0 0], "risk" => %w[الخطورة text 0 1] }.each do |key, (label, type, req, der)|
      post problem_type_fields_url(pt), params: { field: { key: key, label: label.tr("_", " "), data_type: type,
        options: (type == "select" ? "طوارئ\nباطنة" : ""), required: req, derived: der } }
      assert_redirected_to problem_type_url(pt)
    end

    post organization_facts_url(org), params: { fact: { subject: "طوارئ", relation: "is_a", object: "قسم حرج", status: "approved" } }

    post problem_type_rules_url(pt), params: { rule: { code: "R1", description: "حرارة عالية", status: "approved",
      conditions_attributes: { "0" => { field_key: "temp", operator: "in", value: "39,40,41" } },
      conclusions_attributes: { "0" => { kind: "assert", field_key: "risk", value: "high" } } } }
    post problem_type_rules_url(pt), params: { rule: { code: "R2", description: "خطورة عالية في قسم حرج", status: "approved",
      conditions_attributes: { "0" => { field_key: "risk", operator: "eq", value: "high" }, "1" => { field_key: "ward", operator: "is_a", value: "قسم حرج" } },
      conclusions_attributes: { "0" => { kind: "diagnosis", text: "حالة حرجة" }, "1" => { kind: "action", text: "نقل فوري" } } } }
    assert_equal 2, pt.rules.count

    get new_consultation_url(problem_type_id: pt.id)
    assert_select "input[name='inputs[temp]']"
    assert_select "input[name='inputs[risk]']", false # derived fields are never asked

    post consultations_url, params: { problem_type_id: pt.id, inputs: { temp: "40", ward: "طوارئ" } }
    c = Consultation.last
    assert_equal "completed", c.status
    assert_equal %w[R1 R2], c.result["trace"].map { |t| t["rule"] }
    follow_redirect!
    assert_match(/حالة حرجة/, response.body)
  end
end
