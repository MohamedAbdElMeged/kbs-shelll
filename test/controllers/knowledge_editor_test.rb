require "test_helper"

# Knowledge editor: an expert builds a knowledge base from the UI only.
class KnowledgeEditorTest < ActionDispatch::IntegrationTest
  setup do
    @org = organizations(:acme)
    @pt = problem_types(:printer)
  end

  test "dashboard shows drafts waiting for approval and the is_a tree" do
    get organization_url(@org)
    assert_response :success
    assert_select "#drafts"
    assert_select "li", text: /printer/
  end

  test "problem type page lists fields, rules and the try-consultation button" do
    get problem_type_url(@pt)
    assert_response :success
    assert_select "a[href=?]", new_consultation_path(problem_type_id: @pt.id)
  end

  test "rule form renders for new and edit" do
    get new_problem_type_rule_url(@pt)
    assert_response :success
    get edit_rule_url(rules(:r1))
    assert_response :success
  end

  test "create and edit a problem type, field and fact" do
    assert_difference("ProblemType.count") { post organization_problem_types_url(@org), params: { problem_type: { name: "Scanner" } } }
    new_pt = ProblemType.find_by!(name: "Scanner")
    assert_redirected_to problem_type_url(new_pt)

    assert_difference("Field.count") do
      post problem_type_fields_url(new_pt), params: { field: { key: "mode", label: "Mode", data_type: "select", options: "a\nb", required: "1", derived: "0" } }
    end
    assert_equal %w[a b], new_pt.fields.first.option_list

    post problem_type_fields_url(new_pt), params: { field: { key: "Bad Key", label: "x", data_type: "text" } }
    assert_response :unprocessable_content

    assert_difference("Fact.count") { post organization_facts_url(@org), params: { fact: { subject: "a", relation: "is_a", object: "b", status: "approved" } } }
    assert_equal "manual", Fact.last.source
  end

  test "changing or deleting a field key used by rules warns but does not block" do
    field = fields(:severity)
    patch field_url(field), params: { field: { key: "sev", label: field.label, data_type: "text", derived: "1" } }
    assert_redirected_to problem_type_url(@pt)
    assert_match(/R1/, flash[:alert])
    assert_equal "sev", field.reload.key

    assert_difference("Field.count", -1) { delete field_url(field) }
  end

  test "creating a rule with nested conditions and conclusions, source is manual" do
    assert_difference [ "Rule.count", "Condition.count" ], 1 do
      post problem_type_rules_url(@pt), params: { rule: {
        code: "R3", description: "d", status: "approved",
        conditions_attributes: { "0" => { field_key: "status", operator: "in", value: "ok,error" } },
        conclusions_attributes: { "0" => { kind: "diagnosis", text: "t" }, "1" => { kind: "ask", field_key: "status" } }
      } }
    end
    rule = Rule.find_by!(code: "R3")
    assert_equal "manual", rule.source
    assert_equal 2, rule.conclusions.count
  end

  test "rule without conditions or with invalid rows shows errors" do
    post problem_type_rules_url(@pt), params: { rule: { code: "R9", status: "approved" } }
    assert_response :unprocessable_content
    assert_match(/يجب إضافة شرط واحد على الأقل/, response.body)

    post problem_type_rules_url(@pt), params: { rule: { code: "R9", status: "approved",
      conditions_attributes: { "0" => { field_key: "", operator: "eq", value: "" } },
      conclusions_attributes: { "0" => { kind: "diagnosis", text: "" } } } }
    assert_response :unprocessable_content
    assert_no_match(/Conditions field key|translation missing/i, response.body)
  end

  test "editing a rule changes inference; draft rules are ignored until approved" do
    rule = rules(:r1)
    assert_equal %w[R1 R2], fired("error")

    patch rule_url(rule), params: { rule: { status: "draft" } }
    assert_equal "draft", rule.reload.status
    assert_empty fired("error")

    patch approve_rule_url(rule)
    assert_equal "approved", rule.reload.status
    assert_equal %w[R1 R2], fired("error")

    patch rule_url(rule), params: { rule: { conditions_attributes: { "0" => { id: rule.conditions.first.id, value: "ok" } } } }
    assert_empty fired("error")
    assert_equal %w[R1 R2], fired("ok")
  end

  test "removing a condition row via _destroy and approving a draft fact" do
    rule = rules(:r2)
    patch rule_url(rule), params: { rule: { conditions_attributes: {
      "0" => { id: rule.conditions.first.id, _destroy: "1" }, "1" => { field_key: "status", operator: "present" } } } }
    assert_equal [ "status" ], rule.reload.conditions.map(&:field_key)

    fact = facts(:draft_fact)
    patch approve_fact_url(fact)
    assert_equal "approved", fact.reload.status
  end

  private

  def fired(status)
    InferenceEngine.for(@pt.reload, { status: status }).run.trace.map { |t| t[:rule] }
  end
end
