# frozen_string_literal: true

# A place a Hauler hands out Orders, saved so the Crew don't retype it: a
# name, an address and notes. Pickups are made from it, each at a start time.
class PickupSpot < ApplicationRecord
  belongs_to :hauler
  has_many :pickups, dependent: :destroy

  validates :name, presence: true, length: { maximum: 60 }

  def to_s = name
end
