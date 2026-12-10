import { Controller } from "@hotwired/stimulus"

// Lights the header tab of the home page section in view. Off the home page (no sections), the
// server already marked the current tab and this does nothing.
export default class extends Controller {
  static targets = ["tab"]

  connect() {
    this.sections = this.tabTargets
      .map((tab) => document.getElementById(tab.dataset.section))
      .filter(Boolean)
    if (this.sections.length < 2) return
    this.onScroll = () => this.update()
    addEventListener("scroll", this.onScroll, { passive: true })
    this.update()
  }

  disconnect() {
    if (this.onScroll) removeEventListener("scroll", this.onScroll)
  }

  update() {
    const line = this.element.offsetHeight + 80
    let current = this.sections[0]
    for (const section of this.sections) {
      if (section.getBoundingClientRect().top <= line) current = section
    }
    // At the very bottom the last section may be too short to reach the line.
    if (innerHeight + scrollY >= document.documentElement.scrollHeight - 2) current = this.sections.at(-1)
    for (const tab of this.tabTargets) {
      const on = tab.dataset.section === current.id
      tab.classList.toggle("current", on)
      if (on) tab.setAttribute("aria-current", "page")
      else tab.removeAttribute("aria-current")
    }
  }
}
