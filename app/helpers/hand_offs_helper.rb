# frozen_string_literal: true

module HandOffsHelper
  # The Crew's list a Hand-off is on: its Pickup's page, or its Delivery day.
  def crew_hand_off_list_path(hand_off)
    if hand_off.delivery?
      hauler_delivery_path(hand_off.hauler_id, hand_off.delivered_on.iso8601)
    else
      pickup_path(hand_off.pickup)
    end
  end
end
