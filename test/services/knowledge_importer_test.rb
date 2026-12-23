require "test_helper"

class KnowledgeImporterTest < ActiveSupport::TestCase
  FIXTURE = Rails.root.join("test/fixtures/files/university_registration_kb.xlsx")

  setup { @org = Organization.create!(name: "عمادة القبول والتسجيل - جامعة افتراضية") }

  def import(path = FIXTURE)
    doc = @org.documents.new(filename: File.basename(path), status: "failed")
    doc.file.attach(io: File.open(path), filename: File.basename(path))
    doc.save!
    KnowledgeImporter.call(doc)
  end

  test "imports the university file as drafts linked to the document" do
    doc = import
    assert_equal "processed", doc.status, doc.errors_list.inspect
    assert_equal 1, @org.problem_types.count
    pt = @org.problem_types.first
    assert_equal 8, pt.fields.count
    assert_equal %w[منتظم زائر موقوف منسحب مؤجل], pt.fields.find_by(key: "student_status").option_list
    assert pt.fields.find_by(key: "enrollment_state").derived
    assert_equal 5, doc.facts.draft.count
    assert_equal 6, doc.rules.draft.count
    assert doc.rules.all? { |r| r.source == "document" && r.conditions.any? && r.conclusions.any? }
    assert_equal({ "problem_types" => 1, "fields" => 8, "facts" => 5, "rules" => 6 }, doc.summary.slice("problem_types", "fields", "facts", "rules"))
  end

  test "drafts are ignored until approved, then U1 chains into U2" do
    doc = import
    pt = @org.problem_types.first
    inputs = { "student_id" => "1", "course_code" => "C1", "student_status" => "موقوف", "registration_period" => "مفتوحة" }

    assert_equal "no_conclusion", InferenceEngine.for(pt, inputs).run.status

    doc.rules.draft.update_all(status: "approved")
    doc.facts.draft.update_all(status: "approved")
    result = InferenceEngine.for(pt, inputs).run
    assert_equal "completed", result.status
    assert_equal %w[U1 U2], result.trace.map { |t| t[:rule] }
  end

  test "an unknown field_key fails with sheet and row and saves nothing" do
    before = [ ProblemType, Field, Fact, Rule, Condition ].map(&:count)
    doc = import(bad_copy)
    assert_equal "failed", doc.status
    assert_match(/conditions، الصف 2: الحقل student_x غير معرّف/, doc.errors_list.join("\n"))
    assert_equal before, [ ProblemType, Field, Fact, Rule, Condition ].map(&:count)
  end

  private

  # Copy of the fixture whose first condition (conditions sheet, row 2) uses an unknown field key.
  def bad_copy
    require "zip"
    dst = Rails.root.join("tmp/bad_kb_#{SecureRandom.hex(4)}.xlsx")
    buf = Zip::OutputStream.write_buffer do |out|
      Zip::File.open(FIXTURE) do |zf|
        zf.each do |e|
          data = e.get_input_stream.read
          if e.name == "xl/worksheets/sheet6.xml"
            data = data.force_encoding("UTF-8").sub(/<c r="C2"[^>]*>.*?<\/c>/m, '<c r="C2" t="inlineStr"><is><t>student_x</t></is></c>')
          end
          out.put_next_entry(e.name)
          out.write(data)
        end
      end
    end
    File.binwrite(dst, buf.string)
    dst
  end
end
