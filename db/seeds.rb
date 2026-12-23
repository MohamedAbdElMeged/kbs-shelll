# Case study knowledge base: Level 2 support for a rental contracts platform.
# Anonymized example; every example is generic.
# Safe to run again: it rebuilds the organization from scratch.

def add_rule(problem_type, code, description, conditions:, conclusions:)
  problem_type.rules.create!(
    code: code, description: description, source: "manual", status: "approved",
    conditions_attributes: conditions.map { |f, op, v| { field_key: f, operator: op, value: v } },
    conclusions_attributes: conclusions
  )
end

Organization.find_by(name: "منصة العقود الإيجارية - دعم المستوى الثاني")&.destroy

org = Organization.create!(
  name: "منصة العقود الإيجارية - دعم المستوى الثاني",
  description: "دعم التطبيقات من المستوى الثاني لمنصة تصدر عقود إيجار سكنية وتجارية. مثال مجهّل."
)

# ---------- Facts (semantic network, Lecture 4 slide 8) ----------
[
  ["شركة", "ربحية"], ["مؤسسة فردية", "ربحية"],
  ["جمعية خيرية", "غير ربحية"], ["وقف", "غير ربحية"], ["جهة حكومية", "غير ربحية"]
].each do |subject, object|
  org.facts.create!(subject: subject, relation: "is_a", object: object, source: "manual", status: "approved")
end

# ---------- Problem type 1 ----------
download = org.problem_types.create!(
  name: "تعذّر تحميل نسخة العقد",
  description: "The download button for the contract copy is greyed out."
)
status_options = "success\nwarning"
download.fields.create!([
  { key: "contract_number",  label: "رقم العقد",            data_type: "text",    required: true },
  { key: "parties_status",   label: "حالة الأطراف",         data_type: "select",  options: status_options },
  { key: "financial_status", label: "حالة البيانات المالية", data_type: "select",  options: status_options },
  { key: "terms_status",     label: "حالة الشروط والأحكام",  data_type: "select",  options: status_options },
  { key: "button_greyed",    label: "زرار التحميل greyed out", data_type: "boolean" }
])

add_rule(download, "R1", "حالة الأطراف warning يعني فيه طرف مش متحقق منه",
  conditions: [["parties_status", "eq", "warning"]],
  conclusions: [
    { kind: "diagnosis", text: "فيه طرف في العقد مش متحقق منه (unverified)." },
    { kind: "action", text: "اتحقق من الأطراف، وتأكد إن كل طرف verified." }
  ])
add_rule(download, "R2", "البيانات المالية warning يعني القيمة الإيجارية بصفر",
  conditions: [["financial_status", "eq", "warning"]],
  conclusions: [
    { kind: "diagnosis", text: "القيمة الإيجارية بصفر." },
    { kind: "action", text: "راجع جدول الدفعات وإجمالي الفاتورة وصلّحهم." }
  ])
add_rule(download, "R3", "الشروط والأحكام warning يعني فيه شروط إجبارية ناقصة",
  conditions: [["terms_status", "eq", "warning"]],
  conclusions: [
    { kind: "diagnosis", text: "فيه شروط وأحكام إجبارية ناقصة." },
    { kind: "action", text: "حدّد الشروط الناقصة وضيفها." }
  ])
add_rule(download, "R4", "كل الحالات success والزرار greyed out: حالة مستحيلة، فبيانات التذكرة غلط",
  conditions: [
    ["parties_status", "eq", "success"], ["financial_status", "eq", "success"],
    ["terms_status", "eq", "success"], ["button_greyed", "eq", "true"]
  ],
  conclusions: [
    { kind: "diagnosis", text: "بيانات التذكرة متناقضة مع حالة العقد." },
    { kind: "action", text: "رجّع التذكرة لمستوى 1، واطلب لقطة شاشة وتأكيد رقم العقد." }
  ])

# ---------- Problem type 2 ----------
facility = org.problem_types.create!(
  name: "تعذّر إضافة منشأة كطرف في العقد",
  description: "A facility cannot be added as a party to the contract."
)
facility.fields.create!([
  { key: "contract_number", label: "رقم العقد",          data_type: "text", required: true },
  { key: "cr_number",       label: "رقم السجل التجاري",   data_type: "text", required: true },
  { key: "entity_type",     label: "نوع المنشأة",         data_type: "select", required: true,
    options: "شركة\nمؤسسة فردية\nجمعية خيرية\nوقف\nجهة حكومية" },
  { key: "rep_id",          label: "رقم هوية ممثل المنشأة", data_type: "text", required: true },
  { key: "entity_name",     label: "اسم المنشأة",         data_type: "text", required: true },
  { key: "script_result",   label: "نتيجة سكربت جهة السجل التجاري", data_type: "select",
    options: "تم التحديث\nمعلّق\nمنتهي\nغير موجود" },
  { key: "entity_category", label: "تصنيف المنشأة",       data_type: "text", derived: true }
])

add_rule(facility, "C1", "نوع المنشأة is_a ربحية، فالتصنيف ربحية",
  conditions: [["entity_type", "is_a", "ربحية"]],
  conclusions: [{ kind: "assert", field_key: "entity_category", value: "ربحية" }])
add_rule(facility, "C2", "نوع المنشأة is_a غير ربحية، فالتصنيف غير ربحية",
  conditions: [["entity_type", "is_a", "غير ربحية"]],
  conclusions: [{ kind: "assert", field_key: "entity_category", value: "غير ربحية" }])
add_rule(facility, "R5", "المنشأة ربحية، ونتيجة سكربت جهة السجل التجاري لسه مش معروفة",
  conditions: [["entity_category", "eq", "ربحية"], ["script_result", "blank", nil]],
  conclusions: [
    { kind: "action", text: "شغّل سكربت تحديث بيانات المنشأة من جهة السجل التجاري." },
    { kind: "ask", field_key: "script_result" }
  ])
add_rule(facility, "R6", "المنشأة غير ربحية بس متسجّلة بنوع غلط",
  conditions: [["entity_category", "eq", "غير ربحية"]],
  conclusions: [
    { kind: "diagnosis", text: "المنشأة متسجّلة بنوع غلط." },
    { kind: "action", text: "غيّر نوعها لغير ربحية في قاعدة البيانات، وضيف اسم المنشأة، وخلّيها verified." }
  ])
add_rule(facility, "R7", "السجل معلّق أو منتهي في جهة السجل التجاري",
  conditions: [["entity_category", "eq", "ربحية"], ["script_result", "in", "معلّق,منتهي"]],
  conclusions: [
    { kind: "diagnosis", text: "المشكلة من جهة السجل التجاري، مش من المنصة. المنشأة ما تتضافش." },
    { kind: "action", text: "حدّث التذكرة بحالة السجل واقفلها." }
  ])
add_rule(facility, "R8", "السجل مش موجود في جهة السجل التجاري",
  conditions: [["entity_category", "eq", "ربحية"], ["script_result", "eq", "غير موجود"]],
  conclusions: [
    { kind: "diagnosis", text: "بيانات التذكرة غلط: المنشأة مش ربحية أو رقم السجل غلط. المنشأة ما تتضافش." },
    { kind: "action", text: "بلّغ صاحب الطلب واقفل التذكرة." }
  ])
add_rule(facility, "R9", "السكربت حدّث بيانات المنشأة",
  conditions: [["entity_category", "eq", "ربحية"], ["script_result", "eq", "تم التحديث"]],
  conclusions: [{ kind: "action", text: "المنشأة اتحدّثت. المستخدم يقدر يضيفها للعقد دلوقتي." }])

puts "Seeded #{org.name}: #{org.problem_types.count} problem types, " \
     "#{Rule.joins(:problem_type).where(problem_types: { organization_id: org.id }).count} rules, #{org.facts.count} facts"

# =====================================================================
# Second organization: a fictional university registrar.
# Its knowledge arrives through DOCUMENT UPLOAD (KnowledgeImporter), then the expert approves the drafts.
# (the rental platform above = manual acquisition; this one = document acquisition: Lecture 6.)
# =====================================================================
UNIVERSITY = "عمادة القبول والتسجيل - جامعة افتراضية".freeze
Organization.find_by(name: UNIVERSITY)&.destroy

university = Organization.create!(
  name: UNIVERSITY,
  description: "Fictional university registrar: why a student cannot register a course. Knowledge imported from an Excel workbook."
)
workbook = Rails.root.join("db/seeds/university_registration_kb.xlsx")
document = university.documents.new(filename: workbook.basename.to_s, status: "failed")
document.file.attach(io: workbook.open, filename: workbook.basename.to_s,
                     content_type: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
document.save!
KnowledgeImporter.call(document)
raise "University import failed: #{document.errors_list.join(' | ')}" unless document.status == "processed"

document.rules.draft.update_all(status: "approved") # the expert approves the imported drafts
document.facts.draft.update_all(status: "approved")
puts "Seeded #{university.name}: #{university.problem_types.count} problem type, " \
     "#{document.rules.approved.count} rules, #{document.facts.approved.count} facts (from #{document.filename})"

# =====================================================================
# Validation cases (expert verdicts), exported with `bin/rails kbs:export_validation`.
# Consultations are re-run on the CURRENT knowledge base; only the expert's fields are restored.
# =====================================================================
cases_file = Rails.root.join("db/seeds/validation_cases.yml")
if cases_file.exist?
  restored = 0
  Array(YAML.safe_load_file(cases_file)).each do |kase|
    problem_type = Organization.find_by(name: kase["organization"])&.problem_types&.find_by(name: kase["problem_type"])
    unless problem_type
      puts "Skipped validation case #{kase['title'].inspect}: organization/problem type not found " \
           "(#{kase['organization']} / #{kase['problem_type']})"
      next
    end

    consultation = problem_type.consultations.create!(title: kase["title"], inputs: kase["inputs"] || {})
    consultation.evaluate!
    consultation.update!(expert_verdict: kase["expert_verdict"], expert_decision: kase["expert_decision"],
                         expert_note: kase["expert_note"], validated_at: Time.current)
    restored += 1
  rescue ActiveRecord::RecordInvalid => e
    puts "Skipped validation case #{kase['title'].inspect}: #{e.message}"
  end
  puts "Restored #{restored} validation cases"
end
