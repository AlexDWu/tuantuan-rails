import { Controller } from "@hotwired/stimulus"

// Shows the Order's total as the Customer changes quantities. Each quantity
// field carries its line's unit price in data-unit-price-cents. A line the
// Customer can't change (a Crew custom line) gives its quantity in data-quantity.
// On the Crew's form the price is editable too: data-price-field names the id
// of the line's price field, in dollars.
export default class extends Controller {
  static targets = ["quantity", "total"]

  connect() {
    this.formatter = new Intl.NumberFormat("en-US", { style: "currency", currency: "USD" })
    this.update()
  }

  update() {
    const cents = this.quantityTargets.reduce((sum, field) => {
      const quantity = Number("value" in field ? field.value : field.dataset.quantity) || 0
      const priceField = field.dataset.priceField && document.getElementById(field.dataset.priceField)
      const unitCents = priceField ? Number(priceField.value) * 100 : Number(field.dataset.unitPriceCents)
      return sum + quantity * (unitCents || 0)
    }, 0)
    this.totalTarget.textContent = this.formatter.format(Math.round(cents) / 100)
  }
}
