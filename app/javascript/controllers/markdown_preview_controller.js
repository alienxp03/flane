import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "output"]
  static values = { url: String }

  connect() {
    this.timeout = null
  }

  update() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.renderPreview(), 250)
  }

  async renderPreview() {
    const token = document.querySelector("meta[name='csrf-token']")?.content
    const response = await fetch(this.urlValue, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "text/html",
        "X-CSRF-Token": token
      },
      body: JSON.stringify({ content: this.inputTarget.value })
    })

    if (response.ok) {
      this.outputTarget.innerHTML = await response.text()
    }
  }
}
