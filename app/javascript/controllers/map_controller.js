import { Controller } from "@hotwired/stimulus"

// Draws the lines between the addresses, apps and services of a project, and
// lights up what belongs together. Columns under each other get no lines.
export default class extends Controller {
  static targets = ["lines", "address", "app", "service"]

  connect() {
    this.observer = new ResizeObserver(() => this.draw())
    this.observer.observe(this.element)
  }

  disconnect() {
    this.observer.disconnect()
  }

  draw() {
    if (!this.hasLinesTarget) return
    const origin = this.element.getBoundingClientRect()
    const box = (node) => {
      const rect = node.getBoundingClientRect()
      return { left: rect.left - origin.left, right: rect.right - origin.left, y: rect.top - origin.top + rect.height / 2, shown: rect.width > 0 }
    }
    const paths = []
    const connect = (from, to, keys) => {
      if (!from.shown || !to.shown || to.left <= from.right) return
      const bend = (to.left - from.right) / 2
      const path = document.createElementNS("http://www.w3.org/2000/svg", "path")
      path.setAttribute("d", `M${from.right} ${from.y}C${from.right + bend} ${from.y} ${to.left - bend} ${to.y} ${to.left} ${to.y}`)
      path.dataset.keys = keys.join(" ")
      paths.push(path)
    }

    const services = new Map(this.serviceTargets.map((node) => [node.dataset.service, node]))
    const addresses = new Map(this.addressTargets.map((node) => [node.dataset.app, node]))
    this.appTargets.forEach((app) => {
      const start = box(app)
      const address = addresses.get(app.dataset.app)
      if (address) connect(box(address), start, [this.key(app)])
      const used = (app.dataset.services || "").split(" ").filter((id) => services.has(id))
      used.forEach((id, index) => {
        // Spread the ends, so that several lines from one app stay apart.
        const y = start.y + (index - (used.length - 1) / 2) * Math.min(9, 36 / used.length)
        connect({ ...start, y }, box(services.get(id)), [this.key(app), `service-${id}`])
      })
    })
    this.linesTarget.replaceChildren(...paths)
  }

  highlight(event) {
    const node = event.target.closest("[data-map-target]")
    if (!node || node === this.linesTarget) return
    const key = this.key(node)
    const related = new Set([key])
    this.linesTarget.childNodes.forEach((path) => {
      const keys = path.dataset.keys.split(" ")
      const active = keys.includes(key)
      path.classList.toggle("active", active)
      if (active) keys.forEach((each) => related.add(each))
    })
    this.nodes.forEach((each) => each.classList.toggle("active", related.has(this.key(each))))
    this.element.classList.add("map-highlighting")
  }

  clear() {
    this.element.classList.remove("map-highlighting")
  }

  key(node) {
    return node.dataset.service ? `service-${node.dataset.service}` : `app-${node.dataset.app}`
  }

  get nodes() {
    return [...this.addressTargets, ...this.appTargets, ...this.serviceTargets]
  }
}
