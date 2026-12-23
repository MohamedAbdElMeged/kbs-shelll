module ConsultationsHelper
  OPERATOR_LABELS = {
    "eq" => "=", "not_eq" => "≠", "in" => "ضمن", "not_in" => "ليس ضمن",
    "present" => "له قيمة", "blank" => "فارغ", "is_a" => "is_a"
  }.freeze

  STATUS_LABELS = {
    "completed" => ["تم التشخيص", "bg-green-100 text-green-800 ring-green-200"],
    "awaiting_input" => ["بانتظار معلومة إضافية", "bg-amber-100 text-amber-800 ring-amber-200"],
    "invalid" => ["بيانات ناقصة", "bg-red-100 text-red-800 ring-red-200"],
    "no_conclusion" => ["لا يوجد استنتاج", "bg-slate-200 text-slate-800 ring-slate-300"]
  }.freeze

  def verdict_badge(verdict)
    label, css = verdict == "match" ? [ "مطابق لقرار الخبير", "bg-green-100 text-green-800 ring-green-200" ] : [ "غير مطابق", "bg-red-100 text-red-800 ring-red-200" ]
    tag.span(label, class: "inline-block rounded-full px-3 py-1 text-sm font-medium ring-1 ring-inset #{css}")
  end

  def percent(value) = value.nil? ? "—" : "#{(value * 100).round}%"

  def operator_label(op) = OPERATOR_LABELS.fetch(op.to_s, op.to_s)

  def status_badge(status)
    label, css = STATUS_LABELS.fetch(status.to_s, [status.to_s, "bg-gray-100 text-gray-800"])
    tag.span(label, class: "inline-block rounded-full px-3 py-1 text-sm font-medium ring-1 ring-inset #{css}")
  end

  def field_label(problem_type, key)
    problem_type.fields.find { |f| f.key == key.to_s }&.label || key
  end

  # Builds the right input for a field from its definition (the form is generated from the knowledge base).
  def field_input(field, value)
    name = "inputs[#{field.key}]"
    css = "input"

    case field.data_type
    when "select"
      select_tag name, options_for_select(field.option_list, value), include_blank: true, class: css, id: field.key
    when "boolean"
      hidden_field_tag(name, "0", id: nil) +
        check_box_tag(name, "1", value.to_s == "true", id: field.key, class: "h-5 w-5 rounded border-slate-300 accent-indigo-700")
    when "number"
      number_field_tag name, value, class: css, id: field.key
    else
      text_field_tag name, value, class: css, id: field.key
    end
  end
end
