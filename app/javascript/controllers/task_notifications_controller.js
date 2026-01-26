import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static values = {
    ticketId: Number
  }

  connect() {
    this.consumer = createConsumer()
    this.requestNotificationPermission()
    this.subscribeToChannel()
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
    if (this.consumer) {
      this.consumer.disconnect()
    }
  }

  requestNotificationPermission() {
    if ("Notification" in window && Notification.permission === "default") {
      Notification.requestPermission()
    }
  }

  subscribeToChannel() {
    const params = this.hasTicketIdValue ? { ticket_id: this.ticketIdValue } : {}

    this.subscription = this.consumer.subscriptions.create(
      { channel: "TaskNotificationsChannel", ...params },
      {
        received: (data) => this.handleNotification(data)
      }
    )
  }

  handleNotification(data) {
    this.playSound(data.result === "success")
    this.showWebNotification(data)
    this.refreshPage()
  }

  playSound(success) {
    try {
      const audioContext = new (window.AudioContext || window.webkitAudioContext)()
      const oscillator = audioContext.createOscillator()
      const gainNode = audioContext.createGain()

      oscillator.connect(gainNode)
      gainNode.connect(audioContext.destination)

      if (success) {
        // Success sound: pleasant two-tone chime
        oscillator.frequency.setValueAtTime(523.25, audioContext.currentTime) // C5
        oscillator.frequency.setValueAtTime(659.25, audioContext.currentTime + 0.15) // E5
        gainNode.gain.setValueAtTime(0.3, audioContext.currentTime)
        gainNode.gain.exponentialRampToValueAtTime(0.01, audioContext.currentTime + 0.4)
        oscillator.start(audioContext.currentTime)
        oscillator.stop(audioContext.currentTime + 0.4)
      } else {
        // Failure sound: lower descending tone
        oscillator.frequency.setValueAtTime(349.23, audioContext.currentTime) // F4
        oscillator.frequency.setValueAtTime(293.66, audioContext.currentTime + 0.2) // D4
        gainNode.gain.setValueAtTime(0.3, audioContext.currentTime)
        gainNode.gain.exponentialRampToValueAtTime(0.01, audioContext.currentTime + 0.5)
        oscillator.start(audioContext.currentTime)
        oscillator.stop(audioContext.currentTime + 0.5)
      }
    } catch (e) {
      // Web Audio API not supported or blocked
    }
  }

  showWebNotification(data) {
    if (!("Notification" in window)) {
      return
    }

    if (Notification.permission !== "granted") {
      return
    }

    const title = data.result === "success" ? "Task Completed" : "Task Failed"
    const body = `Task for "${data.ticket_title}" has ${data.result === "success" ? "completed successfully" : "failed"}.`

    const notification = new Notification(title, {
      body: body,
      tag: `task-${data.task_run_id}`,
      requireInteraction: false
    })

    notification.onclick = () => {
      window.focus()
      notification.close()
    }

    setTimeout(() => notification.close(), 5000)
  }

  refreshPage() {
    // Use Turbo to refresh the page content
    if (window.Turbo) {
      window.Turbo.visit(window.location.href, { action: "replace" })
    } else {
      window.location.reload()
    }
  }
}
