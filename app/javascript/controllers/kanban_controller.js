import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

export default class extends Controller {
  static targets = ["column"]
  static values = { moveUrl: String }

  connect() {
    this.sortables = this.columnTargets.map((column) =>
      Sortable.create(column, {
        group: "kanban",
        animation: 150,
        ghostClass: "opacity-50",
        onEnd: (event) => this.persist(event)
      })
    )
  }

  disconnect() {
    this.sortables?.forEach((sortable) => sortable.destroy())
  }

  persist(event) {
    const ticketId = event.item.dataset.ticketId
    const targetStatus = event.to.dataset.status
    const sourceStatus = event.from.dataset.status
    const targetIds = this.ticketIds(event.to)
    const sourceIds = this.ticketIds(event.from)
    const token = document.querySelector("meta[name='csrf-token']")?.content

    fetch(this.moveUrlValue.replace(":id", ticketId), {
      method: "PATCH",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "X-CSRF-Token": token
      },
      body: JSON.stringify({
        status: targetStatus,
        target_ticket_ids: targetIds,
        source_status: sourceStatus,
        source_ticket_ids: sourceIds
      })
    })
  }

  ticketIds(column) {
    return Array.from(column.querySelectorAll("[data-ticket-id]")).map((element) => element.dataset.ticketId)
  }
}
