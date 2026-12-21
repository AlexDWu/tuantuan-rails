# frozen_string_literal: true

# A time and place where a Hauler hands Orders to Customers: a Pickup spot
# plus a start time. Any number of Hauls can offer it, so one Pickup gathers
# Orders from several Hauls. Each Customer collecting there has a Hand-off.
class Pickup < ApplicationRecord
  belongs_to :pickup_spot
  has_one :hauler, through: :pickup_spot
  has_many :haul_pickups, dependent: :restrict_with_error
  has_many :hauls, through: :haul_pickups
  has_many :hand_offs, dependent: :restrict_with_error

  validates :starts_at, presence: true

  delegate :name, :address, :notes, to: :pickup_spot

  scope :upcoming, ->(at = Time.current) { where(starts_at: at.beginning_of_day..) }
  scope :by_time, -> { order(:starts_at, :id) }

  # Everyone collecting here, by name, with their Orders, lines and Payments
  # loaded.
  def hand_offs_for_packing
    hand_offs.joins(:user).order('users.name', :id)
             .includes(:user, :payments, orders: [:haul, { order_lines: %i[product size] }])
  end

  def to_s
    "#{name} · #{I18n.l(starts_at, format: :pickup)}"
  end
end
