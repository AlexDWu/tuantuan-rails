# frozen_string_literal: true

# Money a Customer gave the Hauler for a Hand-off, recorded by the Crew.
# Tuantuan records Payments but never handles the money (ADR 0007).
class Payment < ApplicationRecord
  belongs_to :hand_off

  normalizes :method_note, with: ->(note) { note.strip.presence }

  validates :amount_cents, numericality: { only_integer: true, other_than: 0 }
  validates :paid_on, presence: true
end
