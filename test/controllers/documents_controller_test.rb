require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  setup { @org = Organization.create!(name: "جامعة افتراضية") }

  test "upload, review drafts, approve all, then consult and see the source document in the trace" do
    file = fixture_file_upload("university_registration_kb.xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    get new_organization_document_url(@org)
    assert_response :success

    post organization_documents_url(@org), params: { document: { file: file } }
    assert_redirected_to organization_url(@org)
    follow_redirect!
    assert_select "#drafts"
    assert_select "#drafts", text: /university_registration_kb\.xlsx/
    assert_select "#drafts", text: /إذا .* فإن/

    doc = @org.documents.last
    get organization_documents_url(@org)
    assert_response :success
    get download_document_url(doc)
    assert_response :redirect

    patch approve_all_document_url(doc)
    assert_equal 0, doc.rules.draft.count + doc.facts.draft.count
    assert_equal 11, doc.rules.approved.count + doc.facts.approved.count

    pt = @org.problem_types.first
    post consultations_url, params: { problem_type_id: pt.id, inputs: { student_id: "1", course_code: "C", student_status: "موقوف", registration_period: "مفتوحة" } }
    follow_redirect!
    assert_select "span", text: /المصدر: مستند: university_registration_kb\.xlsx/
  end

  test "a missing file is rejected" do
    post organization_documents_url(@org), params: { document: {} }
    assert_response :unprocessable_content
  end
end
