# frozen_string_literal: true

# One Customer receiving their Orders from a Hauler: at one Pickup (and, once
# Delivery exists, by Delivery on one date). An Order joins the Hand-off for
# its Customer and chosen HandOffMethod, which is created as needed, so Orders
# from several Hauls going to the same Pickup are handed off, and paid for,
# together. Stored as its own record so it can later hold a handed-over time,
# a delivery fee and Payments (ADRs 0004, 0007).
class HandOff < ApplicationRecord
  belongs_to :hauler
  belongs_to :user
  belongs_to :pickup, optional: true

  has_many :orders, -> { order(:id) }, dependent: :restrict_with_error, inverse_of: :hand_off

  validates :pickup, presence: true
  validates :pickup, uniqueness: { scope: :user_id }, allow_nil: true
  validate :pickup_of_hauler

  # The Hand-off for `user` at `pickup`, created if they don't have one yet.
  def self.join(hauler:, user:, pickup:)
    find_by(hauler:, user:, pickup:) || create_or_find_by!(hauler:, user:, pickup:)
  end

  # What the Customer owes for the Hand-off: every line of every Order in it.
  def total_cents
    orders.sum(&:total_cents)
  end

  # A Hand-off left with no Orders (its last Order moved to another Pickup or
  # was deleted) isn't happening any more.
  def discard_if_empty
    destroy if orders.reload.none?
  end

  private

  def pickup_of_hauler
    return if pickup.nil? || hauler.nil?

    errors.add(:pickup, 'must be one of this Hauler’s Pickups') if pickup.pickup_spot.hauler_id != hauler_id
  end
end
