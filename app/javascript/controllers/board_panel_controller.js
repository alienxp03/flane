import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["grid", "panel", "frame"]

  connect() {
    this.boundKeydown = this.handleKeydown.bind(this)
    window.addEventListener("keydown", this.boundKeydown)
    this.syncLayout()
  }

  disconnect() {
    if (this.boundKeydown) {
      window.removeEventListener("keydown", this.boundKeydown)
    }
  }

  frameLoad(event) {
    this.syncLayout(event?.target)
  }

  close(event) {
    if (event) {
      event.preventDefault()
    }

    this.frameTarget.innerHTML = ""
    this.syncLayout()
  }

  handleKeydown(event) {
    if (event.key !== "Escape") {
      return
    }

    if (!this.hasFrameTarget) {
      return
    }

    const hasContent = this.frameTarget.innerHTML.trim().length > 0
    if (hasContent) {
      this.close()
    }
  }

  syncLayout(frameElement = this.hasFrameTarget ? this.frameTarget : null) {
    if (!frameElement || !this.hasPanelTarget || !this.hasGridTarget) {
      return
    }

    const hasContent = frameElement.innerHTML.trim().length > 0

    if (hasContent) {
      this.panelTarget.classList.remove("hidden")
      this.gridTarget.classList.add("lg:grid-cols-[minmax(0,1fr)_360px]")
    } else {
      this.panelTarget.classList.add("hidden")
      this.gridTarget.classList.remove("lg:grid-cols-[minmax(0,1fr)_360px]")
    }
  }
}
