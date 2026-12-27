import { Controller } from "@hotwired/stimulus"

// A deploy's log is the page. While it runs, the page follows the newest line until
// the person scrolls up. When it has failed, it opens at the line that says why.
export default class extends Controller {
  static targets = ["steps", "cause", "copy", "status"]
  static values = { running: Boolean }

  connect() {
    this.following = this.runningValue
    this.observer = new MutationObserver(() => this.follow())
    if (this.hasStepsTarget) this.observer.observe(this.stepsTarget, { childList: true, subtree: true })
    addEventListener("scroll", this.scrolled, { passive: true })
    // Turbo scrolls a new page to its top after it is drawn, so wait for that.
    addEventListener("turbo:load", this.open, { once: true })
  }

  disconnect() {
    this.observer.disconnect()
    removeEventListener("scroll", this.scrolled)
    removeEventListener("turbo:load", this.open)
  }

  open = () => {
    if (location.hash) return
    this.runningValue ? this.follow() : this.showCause()
  }

  runningValueChanged(running, before) {
    if (before && !running && this.following) this.showCause()
  }

  scrolled = () => {
    const page = document.documentElement
    this.following = this.runningValue && page.scrollHeight - innerHeight - scrollY < 80
  }

  follow() {
    if (this.runningValue && this.following) scrollTo(0, document.documentElement.scrollHeight)
  }

  showCause() {
    if (!this.hasCauseTarget) return
    // Leave the page at its top when the line is already in sight there.
    if (this.causeTarget.getBoundingClientRect().bottom > innerHeight) this.causeTarget.scrollIntoView({ block: "center" })
  }

  async copy() {
    const lines = [...this.stepsTarget.querySelectorAll(".deploy-line > div")].map((line) => line.textContent)
    let message = "Copied"
    try {
      await navigator.clipboard.writeText(lines.join("\n"))
    } catch {
      message = "Copy failed"
    }
    this.statusTarget.textContent = message
    const label = this.copyTarget.textContent
    this.copyTarget.textContent = message
    setTimeout(() => { this.copyTarget.textContent = label }, 1500)
  }
}
