import { Controller } from "@hotwired/stimulus"

// The running count on the Shortfall screen: how much has been handed out
// against how much was received, flagged when it's more. The server refuses
// to save more than was received either way.
export default class extends Controller {
  static targets = ["amount", "count", "summary", "over"]
  static values = { received: Number }

  connect() {
    this.update()
  }

  update() {
    const total = this.amountTargets.reduce((sum, field) => sum + (Number(field.value) || 0), 0)
    const rounded = Math.round(total * 1000) / 1000
    const over = rounded > this.receivedValue

    this.countTarget.textContent = String(rounded)
    this.summaryTarget.classList.toggle("text-red-700", over)
    this.overTarget.classList.toggle("hidden", !over)
  }
}
