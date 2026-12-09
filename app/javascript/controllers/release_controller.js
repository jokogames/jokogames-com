import { Controller } from "@hotwired/stimulus"

// A project card: shows the repository's latest GitHub release, and greys the card out while the
// project's own page is not deployed yet. Releases are cached for an hour per visitor, because the
// GitHub API allows 60 anonymous requests an hour per address.
const TTL = 3600e3

export default class extends Controller {
  static targets = ["tags"]
  static values = { repo: String, probe: Boolean, soon: String, latest: String }

  connect() {
    this.showRelease()
    if (this.probeValue) this.probePage()
  }

  showRelease() {
    const key = "release:" + this.repoValue
    let cached = null
    try { cached = JSON.parse(localStorage.getItem(key)) } catch {}
    if (cached && Date.now() - cached.at < TTL) return this.addTag(cached.tag)

    fetch(`https://api.github.com/repos/jokogames/${this.repoValue}/releases/latest`)
      .then((r) => (r.ok ? r.json() : r.status === 404 ? {} : Promise.reject()))
      .then((release) => {
        const tag = release.tag_name || ""
        try { localStorage.setItem(key, JSON.stringify({ tag, at: Date.now() })) } catch {}
        this.addTag(tag)
      })
      .catch(() => cached && this.addTag(cached.tag))
  }

  addTag(tag) {
    if (!tag) return
    const ver = document.createElement("span")
    ver.className = "ver"
    ver.textContent = tag
    ver.title = this.latestValue
    this.tagsTarget.append(ver)
  }

  probePage() {
    fetch(this.element.getAttribute("href"), { method: "HEAD" })
      .then((r) => { if (!r.ok) throw 0 })
      .catch(() => {
        this.element.classList.add("soon")
        this.element.querySelector("h3").dataset.soon = this.soonValue
        this.element.removeAttribute("href")
      })
  }
}
