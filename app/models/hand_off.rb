# frozen_string_literal: true

# One Customer receiving their Orders from a Hauler: at one Pickup (and, once
# Delivery exists, by Delivery on one date). An Order joins the Hand-off for
# its Customer and chosen HandOffMethod, which is created as needed, so Orders
# from several Hauls going to the same Pickup are handed off, and paid for,
# together. Stored as its own record so it holds when it was handed over and
# the Payments made for it (ADRs 0004, 0007).
class HandOff < ApplicationRecord
  belongs_to :hauler
  belongs_to :user
  belongs_to :pickup, optional: true

  has_many :orders, -> { order(:id) }, dependent: :restrict_with_error, inverse_of: :hand_off
  has_many :payments, -> { order(:paid_on, :id) }, dependent: :delete_all, inverse_of: :hand_off

  scope :handed_over, -> { where.not(handed_over_at: nil) }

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

  # The Customer has their produce. Their first Hand-off handed over means
  # they're no longer a New Customer.
  def hand_over!
    update!(handed_over_at: Time.current) unless handed_over?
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
  # changed after it was paid is settled by paying the difference.
  def mark_paid!(paid_on: Date.current, method_note: nil)
    raise ArgumentError, 'nothing is owed' unless balance_cents.positive?

    payments.create!(amount_cents: balance_cents, paid_on:, method_note:)
  end

  # A Hand-off left with no Orders (its last Order moved to another Pickup or
  # was deleted) isn't happening any more, unless it was already paid for or
  # handed over: then it stays, showing any credit owed back.
  def discard_if_empty
    destroy if orders.reload.none? && payments.none? && !handed_over?
  end

  private

  def pickup_of_hauler
    return if pickup.nil? || hauler.nil?

    errors.add(:pickup, 'must be one of this Hauler’s Pickups') if pickup.pickup_spot.hauler_id != hauler_id
  end
end
