# frozen_string_literal: true

# One Customer receiving their Orders from a Hauler: at one Pickup, or by
# Delivery on one date. An Order joins the Hand-off for its Customer and
# chosen HandOffMethod, which is created as needed, so Orders from several
# Hauls going to the same Pickup, or delivered on the same day, are handed
# off, and paid for, together. Stored as its own record so it can hold a
# Delivery's fee, a handed-over time and Payments (ADRs 0004, 0007).
class HandOff < ApplicationRecord
  include DollarAmount

  belongs_to :hauler
  belongs_to :user
  belongs_to :pickup, optional: true

  has_many :orders, -> { order(:id) }, dependent: :restrict_with_error, inverse_of: :hand_off

  # A Delivery's fee: the Customer's delivery fee when the Delivery is made,
  # which the Crew can change for this one Delivery (ADR 0004).
  dollar_amount :delivery_fee

  validate :pickup_or_delivery
  validates :pickup, uniqueness: { scope: :user_id }, allow_nil: true
  validates :delivered_on, uniqueness: { scope: %i[hauler_id user_id] }, allow_nil: true
  validates :delivery_fee_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, if: :delivery?
  validate :pickup_of_hauler

  scope :deliveries, -> { where.not(delivered_on: nil) }
  # By the day they happen, latest first.
  scope :newest_first, lambda {
    left_joins(:pickup)
      .order(Arel.sql('COALESCE(hand_offs.delivered_on, DATE(pickups.starts_at)) DESC, hand_offs.id DESC'))
  }

  # The Hand-off for `user` at `pickup`, or by Delivery on `delivered_on`,
  # created if they don't have one yet. A new Delivery charges the Customer's
  # delivery fee.
  def self.join(hauler:, user:, pickup: nil, delivered_on: nil)
    find_by(hauler:, user:, pickup:, delivered_on:) ||
      create_or_find_by!(hauler:, user:, pickup:, delivered_on:) do |hand_off|
        hand_off.delivery_fee_cents = hauler.delivery_fee_cents_for(user) if delivered_on
      end
  end

  def delivery?
    delivered_on.present?
  end

  # What the Customer owes for the Hand-off: every line of every Order in it,
  # plus the fee if it's a Delivery. One fee per Delivery, however many
  # Orders are in it (ADR 0004).
  def total_cents
    orders.sum(&:total_cents) + delivery_fee_cents.to_i
  end

  # Where a Delivery goes: the address on the Customer's membership.
  def delivery_address
    CustomerMembership.find_by(hauler_id:, user_id:)&.delivery_address
  end

  # A Hand-off left with no Orders (its last Order moved elsewhere or was
  # deleted) isn't happening any more.
  def discard_if_empty
    destroy if orders.reload.none?
  end

  private

  def pickup_or_delivery
    errors.add(:base, 'must be at a Pickup or by Delivery') unless pickup.nil? ^ delivered_on.nil?
  end

  def pickup_of_hauler
    return if pickup.nil? || hauler.nil?

    errors.add(:pickup, 'must be one of this Hauler’s Pickups') if pickup.pickup_spot.hauler_id != hauler_id
  end
end
