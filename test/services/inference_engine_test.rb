require "test_helper"

# Runs the rental-contracts case-study knowledge base (db/seeds.rb) through the engine.
class InferenceEngineTest < ActiveSupport::TestCase
  setup do
    Rails.application.load_seed
    org = Organization.find_by!(name: "منصة العقود الإيجارية - دعم المستوى الثاني")
    @download = org.problem_types.find_by!(name: "تعذّر تحميل نسخة العقد")
    @facility = org.problem_types.find_by!(name: "تعذّر إضافة منشأة كطرف في العقد")
    @facility_base = { contract_number: "1", cr_number: "2", rep_id: "3", entity_name: "منشأة تجريبية" }
  end

  def fired(result) = result.trace.map { |t| t[:rule] }

  test "missing required field stops before inference (V1)" do
    r = InferenceEngine.for(@download, { parties_status: "warning" }).run
    assert_equal "invalid", r.status
    assert_equal ["contract_number"], r.missing_fields
  end

  test "independent rules: two warnings fire R1 and R2" do
    r = InferenceEngine.for(@download, { contract_number: "1", parties_status: "warning",
                                         financial_status: "warning", terms_status: "success" }).run
    assert_equal "completed", r.status
    assert_equal %w[R1 R2], fired(r)
  end

  test "consistency rule R4 with a checked checkbox" do
    r = InferenceEngine.for(@download, { contract_number: "1", parties_status: "success", financial_status: "success",
                                         terms_status: "success", button_greyed: "1" }).run
    assert_equal %w[R4], fired(r)
  end

  test "stage 1: C1 chains into R5, which asks for the script result" do
    r = InferenceEngine.for(@facility, @facility_base.merge(entity_type: "شركة")).run
    assert_equal "awaiting_input", r.status
    assert_equal %w[C1 R5], fired(r)
    assert_equal "script_result", r.asks.first[:field]
  end

  test "stage 2: script result decides R7, R8 or R9" do
    { "منتهي" => "R7", "معلّق" => "R7", "غير موجود" => "R8", "تم التحديث" => "R9" }.each do |answer, rule|
      r = InferenceEngine.for(@facility, @facility_base.merge(entity_type: "شركة", script_result: answer)).run
      assert_equal ["C1", rule], fired(r), "script_result = #{answer}"
      assert_equal "completed", r.status
    end
  end

  test "non-profit facility: C2 then R6" do
    r = InferenceEngine.for(@facility, @facility_base.merge(entity_type: "وقف")).run
    assert_equal %w[C2 R6], fired(r)
    assert_equal "غير ربحية", r.memory["entity_category"]
  end

  test "draft rules are ignored until the expert approves them" do
    @download.rules.find_by!(code: "R1").update!(status: "draft")
    r = InferenceEngine.for(@download, { contract_number: "1", parties_status: "warning" }).run
    assert_equal "no_conclusion", r.status
  end

  test "consultation in two stages" do
    c = @facility.consultations.create!(inputs: @facility_base.merge(entity_type: "شركة"))
    assert_equal "awaiting_input", c.evaluate!.status
    c.update!(inputs: c.inputs.merge("script_result" => "تم التحديث"))
    assert_equal "completed", c.evaluate!.status
    assert_equal "completed", c.reload.status
  end
end
