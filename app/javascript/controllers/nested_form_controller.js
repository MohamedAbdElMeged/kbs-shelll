import { Controller } from "@hotwired/stimulus"

// Adds/removes rows of nested attributes (conditions, conclusions) without any library.
export default class extends Controller {
  static targets = ["container", "template"]

  add(event) {
    event.preventDefault()
    const id = `${Date.now()}${Math.floor(Math.random() * 1000)}`
    this.containerTarget.insertAdjacentHTML("beforeend", this.templateTarget.innerHTML.replaceAll("NEW_RECORD", id))
    this.dispatch("changed")
  }

  remove(event) {
    event.preventDefault()
    const row = event.target.closest("[data-nested-row]")
    const destroy = row.querySelector("input[name$='[_destroy]']")
    if (row.dataset.persisted === "true" && destroy) {
      destroy.value = "1"            // existing record: mark for destruction, keep it in the form
      row.classList.add("hidden")
      row.dataset.removed = "true"
    } else {
      row.remove()
    }
    this.dispatch("changed")
  }
}
