import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["agent", "model", "flags"]
  static values = { map: Object, flagsMap: Object }

  connect() {
    this.refreshModels()
  }

  refreshModels() {
    const provider = this.agentTarget.value
    const models = this.mapValue[provider] || []
    const current = this.modelTarget.value

    this.modelTarget.innerHTML = ""
    models.forEach((model) => {
      const option = document.createElement("option")
      option.value = model
      option.textContent = model
      this.modelTarget.appendChild(option)
    })

    if (models.length === 0) {
      return
    }

    this.modelTarget.value = models.includes(current) ? current : models[0]

    this.refreshFlags(provider)
  }

  lockFlags() {
    if (!this.hasFlagsTarget) return
    this.flagsTarget.dataset.autofill = "false"
  }

  refreshFlags(provider) {
    if (!this.hasFlagsTarget || !this.hasFlagsMapValue) return
    if (this.flagsTarget.dataset.autofill === "false") return

    const defaultFlags = this.flagsMapValue[provider] || ""
    this.flagsTarget.value = defaultFlags
  }
}
