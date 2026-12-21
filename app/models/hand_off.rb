# frozen_string_literal: true

# One Customer receiving their Orders from a Hauler: at one Pickup, or by
# Delivery on one date. An Order joins the Hand-off for its Customer and
# chosen HandOffMethod, which is created as needed, so Orders from several
# Hauls going to the same Pickup, or delivered on the same day, are handed
# off, and paid for, together. Stored as its own record so it holds a
# Delivery's fee, when it was handed over, and the Payments made for it
# (ADRs 0004, 0007).
class HandOff < ApplicationRecord
  include DollarAmount

  belongs_to :hauler
  belongs_to :user
  belongs_to :pickup, optional: true

  has_many :orders, -> { order(:id) }, dependent: :restrict_with_error, inverse_of: :hand_off
  has_many :payments, -> { order(:paid_on, :id) }, dependent: :delete_all, inverse_of: :hand_off

  scope :handed_over, -> { where.not(handed_over_at: nil) }

  # A Delivery's fee: the Customer's delivery fee when the Delivery is made,
  # which the Crew can change for this one Delivery (ADR 0004).
  dollar_amount :delivery_fee

  validate :pickup_or_delivery
  validates :pickup, uniqueness: { scope: :user_id }, allow_nil: true
  validates :delivered_on, uniqueness: { scope: %i[hauler_id user_id] }, allow_nil: true
  validates :delivery_fee_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, if: :delivery?
  validate :pickup_of_hauler

  scope :deliveries, -> { where.not(delivered_on: nil) }
  # By the day they happen, latest first. Sorted here rather than in SQL, so
  # a Pickup's day is its day in the app's time zone, not in UTC.
  def self.newest_first
    includes(:pickup).sort_by { [it.happens_on, it.id] }.reverse
  end

  # By the day they happen, earliest first: a day's Deliveries, then its
  # Pickups by time.
  def self.oldest_first
    includes(:pickup).sort_by { [it.happens_on, it.delivery? ? 0 : it.pickup.starts_at.to_i, it.id] }
  end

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

  # The day it happens: the Delivery day, or the day of the Pickup.
  def happens_on
    delivered_on || pickup.starts_at.to_date
  end

  # What the Customer owes for the Hand-off: every line of every Order in it,
  # plus the fee if it's a Delivery. One fee per Delivery, however many
  # Orders are in it (ADR 0004), and none once it has no Orders left (kept
  # only because it was paid for or handed over).
  def total_cents
    return 0 if orders.none?

    orders.sum(&:total_cents) + delivery_fee_cents.to_i
  end

  # Where it happens, as the Crew see it: its Pickup, or its Delivery day.
  def place_name
    delivery? ? 'Delivery' : pickup.name
  end

  # Where a Delivery goes: the address on the Customer's membership.
  def delivery_address
    CustomerMembership.find_by(hauler_id:, user_id:)&.delivery_address
  end

  # The Customer has their produce. Their first Hand-off handed over means
  # they're no longer a New Customer.
  def hand_over!
    update!(handed_over_at: Time.current) unless handed_over?
  end

  # Undoes hand_over!, for a mis-tap: if it was the Customer's first Hand-off
  # handed over, they're a New Customer again.
  def undo_hand_over!
    update!(handed_over_at: nil)
  end

  def handed_over?
    handed_over_at.present?
  end

  def paid_cents
    payments.sum(&:amount_cents)
  end

  # What the Customer still owes: the total less every Payment. Below zero is
  # credit, as when the Crew take something off after it was paid for.
  def balance_cents
    total_cents - paid_cents
  end

  # Nothing owed and nothing in credit, after at least one Payment.
  def paid?
    payments.any? && balance_cents.zero?
  end

  # "Mark paid": records a Payment for the current balance, so a Hand-off
  # changed after it was paid is settled by paying the difference. Returns
  # nil, recording nothing, when nothing is owed. The row lock re-reads the
  # balance once any other Payment being recorded for it is in, so two taps
  # at once record one Payment (SQLite's IMMEDIATE transactions serialise
  # writers).
  def mark_paid!(paid_on: Date.current, method_note: nil)
    with_lock do
      payments.create!(amount_cents: balance_cents, paid_on:, method_note:) if balance_cents.positive?
    end
  end

  # A Hand-off left with no Orders (its last Order moved elsewhere or was
  # deleted) isn't happening any more, unless it was already paid for or
  # handed over: then it stays, showing any credit owed back.
  def discard_if_empty
    destroy if orders.reload.none? && payments.none? && !handed_over?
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
