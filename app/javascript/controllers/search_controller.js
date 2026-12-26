import { Controller } from "@hotwired/stimulus"

// Filters links that are already on the page, so there is nothing to wait for.
export default class extends Controller {
  static targets = ["input", "result", "empty"]

  connect() {
    if (/Mac|iPhone|iPad/.test(navigator.platform)) {
      document.querySelectorAll("[data-shortcut-hint]").forEach(hint => { hint.textContent = "⌘K" })
    }
    this.filter()
  }

  toggle(event) {
    event.preventDefault()
    if (this.element.open) return this.element.close()

    this.element.showModal()
    this.inputTarget.select()
  }

  // A click on the backdrop lands on the dialog itself.
  dismiss(event) {
    if (event.target === this.element) this.element.close()
  }

  filter() {
    const words = this.inputTarget.value.toLowerCase().split(/\s+/).filter(Boolean)
    this.resultTargets.forEach(result => {
      result.hidden = !words.every(word => result.dataset.searchText.includes(word))
    })
    this.emptyTarget.hidden = this.visible.length > 0
    this.select(this.visible[0])
  }

  navigate(event) {
    const results = this.visible
    const index = results.indexOf(this.selected)

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      this.select(results[(index + step + results.length) % results.length])
    } else if (event.key === "Enter") {
      event.preventDefault()
      this.selected?.click()
      this.element.close()
    }
  }

  select(result) {
    this.resultTargets.forEach(each => each.setAttribute("aria-selected", each === result))
    if (result) {
      this.inputTarget.setAttribute("aria-activedescendant", result.id)
      result.scrollIntoView({ block: "nearest" })
    } else {
      this.inputTarget.removeAttribute("aria-activedescendant")
    }
  }

  get visible() { return this.resultTargets.filter(result => !result.hidden) }
  get selected() { return this.visible.find(result => result.getAttribute("aria-selected") === "true") }
}
