import { Controller } from "@hotwired/stimulus"

// The options textarea only matters for "select" fields.
export default class extends Controller {
  static targets = ["type", "options", "required", "derived"]

  connect() { this.toggle() }

  toggle() {
    this.optionsTarget.classList.toggle("hidden", this.typeTarget.value !== "select")
    const derived = this.derivedTarget.checked
    this.requiredTarget.disabled = derived   // derived fields are never entered by the user
    if (derived) this.requiredTarget.checked = false
  }
}
