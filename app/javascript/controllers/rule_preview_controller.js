import { Controller } from "@hotwired/stimulus"

// Live readable preview of the rule: "إذا ... و ... فإن ...".
export default class extends Controller {
  static targets = ["output"]

  connect() { this.update() }

  update() {
    const conds = this.rows("condition").map((row) => {
      const field = this.selected(row, "field_key")
      const opSel = row.querySelector("[name$='[operator]']")
      const op = opSel.value
      const label = opSel.selectedOptions[0]?.text || ""
      const value = row.querySelector("[name$='[value]']").value.trim()
      const needsValue = !["present", "blank"].includes(op)
      return [field, label, needsValue ? (value ? `«${value}»` : "…") : ""].filter(Boolean).join(" ")
    })

    const concs = this.rows("conclusion").map((row) => {
      const kind = row.querySelector("[name$='[kind]']").value
      const field = this.selected(row, "field_key")
      const value = row.querySelector("[name$='[value]']").value.trim()
      const text = row.querySelector("[name$='[text]']").value.trim()
      switch (kind) {
        case "diagnosis": return `التشخيص: ${text || "…"}`
        case "action": return `الإجراء المقترح: ${text || "…"}`
        case "assert": return `تعيين ${field} = ${value ? `«${value}»` : "…"}`
        case "ask": return `سؤال المستخدم عن ${field}`
        default: return ""
      }
    })

    const lines = []
    lines.push(conds.length ? `إذا ${conds.join("\nو ")}` : "إذا …")
    lines.push(concs.length ? `فإن ${concs.join("\nو ")}` : "فإن …")
    this.outputTarget.textContent = lines.join("\n")
  }

  rows(kind) {
    return [...this.element.querySelectorAll(`[data-${kind}-row]`)].filter((row) => !row.dataset.removed)
  }

  selected(row, name) {
    const select = row.querySelector(`[name$='[${name}]']`)
    const option = select?.selectedOptions[0]
    return option?.dataset.label || option?.text || "…"
  }
}
