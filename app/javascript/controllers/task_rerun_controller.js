import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button"]

  submit(event) {
    // Disable the button immediately to prevent double-clicks
    const button = this.buttonTarget
    button.disabled = true
    button.classList.remove("bg-emerald-500/20", "hover:bg-emerald-500/30", "text-emerald-200")
    button.classList.add("bg-slate-700/40", "text-slate-500", "cursor-not-allowed")

    // Store original text for restoration if needed
    const originalText = button.textContent

    // Update button text to show it's being processed
    button.innerHTML = `
      <svg class="animate-spin h-3 w-3 inline mr-1.5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
      </svg>
      Enqueueing...
    `
  }
}
