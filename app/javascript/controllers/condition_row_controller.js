import { Controller } from "@hotwired/stimulus"

// Hides the value input for operators that need none (present / blank) and shows hints.
export default class extends Controller {
  static targets = ["operator", "valueWrap", "value", "hint"]
  static values = { hints: Object }

  connect() { this.toggle() }

  toggle() {
    const op = this.operatorTarget.value
    const noValue = ["present", "blank"].includes(op)
    this.valueWrapTarget.classList.toggle("hidden", noValue)
    this.valueTarget.disabled = noValue
    this.hintTarget.textContent = this.hintsValue[op] || ""
  }
}
