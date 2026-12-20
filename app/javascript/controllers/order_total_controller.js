import { Controller } from "@hotwired/stimulus"

// Shows the Order's total as the Customer changes quantities. Each quantity
// field carries its line's unit price in data-unit-price-cents. A line the
// Customer can't change (a Crew custom line) gives its quantity in data-quantity.
export default class extends Controller {
  static targets = ["quantity", "total"]

  connect() {
    this.formatter = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" })
    this.update()
  }

  update() {
    const cents = this.quantityTargets.reduce((sum, field) => {
      const quantity = Number("value" in field ? field.value : field.dataset.quantity) || 0
      return sum + quantity * Number(field.dataset.unitPriceCents)
    }, 0)
    this.totalTarget.textContent = this.formatter.format(Math.round(cents) / 100)
  }
}
