# frozen_string_literal: true

# A way a Haul offers to get an Order to its Customer: one of the Pickups it
# offers (Delivery on a date is to come). A Customer chooses one by its `key`
# on their Order, and the Order joins their Hand-off for it. Two Hauls
# offering the same Pickup offer the same HandOffMethod, so their Orders meet
# in one Hand-off.
HandOffMethod = Data.define(:pickup) do
  def self.offered_by(haul)
    haul.pickups.includes(:pickup_spot).by_time.map { new(pickup: it) }
  end

  # The method an existing Hand-off was made for.
  def self.of(hand_off)
    new(pickup: hand_off.pickup) if hand_off
  end

  # Identifies the method in forms: "pickup-12".
  def key
    "pickup-#{pickup.id}"
  end

  delegate :to_s, to: :pickup

  def hand_off_for(order)
    HandOff.join(hauler: order.haul.hauler, user: order.user, pickup:)
  end
end
