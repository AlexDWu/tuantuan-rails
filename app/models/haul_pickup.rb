# frozen_string_literal: true

# A Pickup a Haul offers. Customers ordering from the Haul choose one.
class HaulPickup < ApplicationRecord
  belongs_to :haul
  belongs_to :pickup

  validates :pickup, uniqueness: { scope: :haul_id }
  validate :same_hauler

  private

  def same_hauler
    return if haul.nil? || pickup.nil?

    errors.add(:pickup, 'must be one of this Hauler’s Pickups') if pickup.pickup_spot.hauler_id != haul.hauler_id
  end
end
