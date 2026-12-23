module ApplicationHelper
  SOURCE_LABELS = { "manual" => "إدخال يدوي", "document" => "مستند" }.freeze
  STATUS_LABELS = { "draft" => "مسودة", "approved" => "معتمد" }.freeze
  KIND_LABELS = { "diagnosis" => "تشخيص", "action" => "إجراء", "assert" => "استنتاج قيمة", "ask" => "سؤال" }.freeze

  def source_label(value) = SOURCE_LABELS.fetch(value.to_s, value)

  def kind_label(value) = KIND_LABELS.fetch(value.to_s, value)

  def approval_badge(value)
    css = value.to_s == "approved" ? "bg-green-100 text-green-800 ring-green-200" : "bg-slate-100 text-slate-700 ring-slate-200"
    tag.span(STATUS_LABELS.fetch(value.to_s, value), class: "inline-block rounded-full px-2.5 py-0.5 text-xs font-medium ring-1 ring-inset #{css}")
  end

  def document_status_badge(value)
    label, css = value.to_s == "processed" ? [ "تمت المعالجة", "bg-green-100 text-green-800 ring-green-200" ] : [ "فشل", "bg-red-100 text-red-800 ring-red-200" ]
    tag.span(label, class: "inline-block rounded-full px-2.5 py-0.5 text-xs font-medium ring-1 ring-inset #{css}")
  end

  # A rule in readable Arabic: إذا ... و ... فإن ...
  def rule_sentence(rule)
    pt = rule.problem_type
    conds = rule.conditions.map do |c|
      [ field_label(pt, c.field_key), operator_label(c.operator), c.value ].compact_blank.join(" ")
    end
    concs = rule.conclusions.map do |c|
      case c.kind
      when "diagnosis" then "التشخيص: #{c.text}"
      when "action" then "الإجراء: #{c.text}"
      when "assert" then "يُستنتج #{field_label(pt, c.field_key)} = #{c.value}"
      else "يُسأل عن #{field_label(pt, c.field_key)}"
      end
    end
    "إذا #{conds.join(' و ')} فإن #{concs.join(' و ')}"
  end

  # Filename of the document a rule came from (looked up by problem type + code, as the trace only stores the code).
  def rule_document_name(problem_type, code)
    problem_type.rules.find { |r| r.code == code }&.document&.filename
  end

  def source_options = SOURCE_LABELS.map { |k, v| [ v, k ] }
  def status_options = STATUS_LABELS.map { |k, v| [ v, k ] }

  # Organization currently in context (rules and facts always belong to one).
  def context_organization
    @organization_in_context
  end

  def delete_button(label, record_or_url, confirm: "هل أنت متأكد من الحذف؟")
    button_to label, record_or_url, method: :delete, class: "btn-danger", form_class: "inline", data: { turbo_confirm: confirm }
  end

  OPERATOR_FORM_LABELS = {
    "eq" => "يساوي", "not_eq" => "لا يساوي", "in" => "ضمن القائمة", "not_in" => "ليس ضمن القائمة",
    "present" => "له قيمة", "blank" => "فارغ", "is_a" => "هو من نوع (is_a)"
  }.freeze

  DATA_TYPE_LABELS = { "text" => "نص", "number" => "رقم", "select" => "قائمة اختيار", "boolean" => "نعم/لا" }.freeze

  def operator_options = OPERATOR_FORM_LABELS.map { |k, v| [ v, k ] }
  def kind_options = KIND_LABELS.map { |k, v| [ v, k ] }
  def data_type_options = DATA_TYPE_LABELS.map { |k, v| [ v, k ] }
  def data_type_label(value) = DATA_TYPE_LABELS.fetch(value.to_s, value)

  # [[label, key, data-label], ...] grouped: derived fields first (targets of "assert"), then input fields.
  def field_select_groups(problem_type)
    fields = problem_type.fields.sort_by(&:id)
    opt = ->(f) { [ "#{f.label} (#{f.key})", f.key, { "data-label" => f.label } ] }
    { "حقول مُستنتَجة (Derived)" => fields.select(&:derived).map(&opt),
      "حقول الإدخال" => fields.reject(&:derived).map(&opt) }.reject { |_, v| v.empty? }
  end

  # Suggestions for value inputs: fact subjects/objects and options of select fields.
  def term_suggestions(problem_type)
    facts = problem_type.organization.facts
    (facts.map(&:subject) + facts.map(&:object) + problem_type.fields.flat_map(&:option_list)).uniq.sort
  end

  # is_a hierarchy as nested hashes: parent => children (roots are categories that are not a subject).
  def isa_roots(facts)
    isa = facts.select { |f| f.relation == "is_a" && f.status == "approved" }
    children = isa.group_by(&:object).transform_values { |fs| fs.map(&:subject).uniq }
    roots = (children.keys - isa.map(&:subject)).sort
    [ roots, children ]
  end

  def render_isa_tree(node, children, seen = [])
    return "".html_safe if seen.include?(node)

    kids = children[node] || []
    content = tag.span(node, class: "font-medium")
    inner = kids.any? ? tag.ul(safe_join(kids.sort.map { |k| render_isa_tree(k, children, seen + [ node ]) }), class: "ms-5 mt-1 space-y-1 border-s border-slate-200 ps-3") : "".html_safe
    tag.li(content + inner)
  end
end
