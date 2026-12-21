# frozen_string_literal: true

# A way a Haul offers to get an Order to its Customer: one of the Pickups it
# offers, or Delivery on the Haul's delivery date. A Customer chooses one by
# its `key` on their Order, and the Order joins their Hand-off for it. Two
# Hauls offering the same Pickup, or Delivery on the same date, offer the
# same HandOffMethod, so their Orders meet in one Hand-off (and a Delivery
# charges one fee, ADR 0004).
HandOffMethod = Data.define(:pickup, :delivered_on) do
  def self.offered_by(haul)
    pickups = haul.pickups.includes(:pickup_spot).by_time.map { pickup(it) }
    haul.delivery_on ? pickups + [delivery(haul.delivery_on)] : pickups
  end

  def self.pickup(pickup) = new(pickup:, delivered_on: nil)

  def self.delivery(date) = new(pickup: nil, delivered_on: date)

  # For telling a Customer to choose among `methods`: "a Pickup", or "a
  # Pickup or Delivery" when Delivery is one of them.
  def self.a(methods)
    methods.any?(&:delivery?) ? 'a Pickup or Delivery' : 'a Pickup'
  end

  # "one of the Pickups", or "a Pickup or the Delivery".
  def self.one_of(methods)
    methods.any?(&:delivery?) ? 'a Pickup or the Delivery' : 'one of the Pickups'
  end

  # The method an existing Hand-off was made for.
  def self.of(hand_off)
    return unless hand_off

    hand_off.delivery? ? delivery(hand_off.delivered_on) : pickup(hand_off.pickup)
  end

  def delivery? = delivered_on.present?

  # Identifies the method in forms: "pickup-12" or "delivery-2026-12-26".
  def key
    delivery? ? "delivery-#{delivered_on.iso8601}" : "pickup-#{pickup.id}"
  end

  def to_s
    delivery? ? "Delivery · #{I18n.l(delivered_on, format: :delivery)}" : pickup.to_s
  end

  def hand_off_for(order)
    HandOff.join(hauler: order.haul.hauler, user: order.user, pickup:, delivered_on:)
  end
end
