import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["path", "notice"]
  static values = { pickPath: String }

  async pick() {
    if (!this.hasPathTarget) return
    if (!this.hasPickPathValue) return

    const token = document.querySelector("meta[name='csrf-token']")?.content
    this.note("")

    const response = await fetch(this.pickPathValue, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "X-CSRF-Token": token
      },
      body: JSON.stringify({})
    })

    const data = await response.json().catch(() => ({}))
    if (response.ok && data.path) {
      this.pathTarget.value = data.path
    } else {
      this.note(data.error || "Unable to open folder picker.")
    }
  }

  note(message) {
    if (!this.hasNoticeTarget) return
    this.noticeTarget.textContent = message
  }
}
