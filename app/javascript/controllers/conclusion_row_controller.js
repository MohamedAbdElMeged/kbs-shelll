import { Controller } from "@hotwired/stimulus"

// Shows only the inputs that make sense for the conclusion kind:
// diagnosis/action -> text; assert -> field + value; ask -> field.
export default class extends Controller {
  static targets = ["kind", "part"]

  connect() { this.toggle() }

  toggle() {
    const kind = this.kindTarget.value
    this.partTargets.forEach((part) => {
      const show = part.dataset.kinds.split(" ").includes(kind)
      part.classList.toggle("hidden", !show)
      part.querySelectorAll("input, select, textarea").forEach((el) => (el.disabled = !show))
    })
  }
}
