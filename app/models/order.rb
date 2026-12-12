# frozen_string_literal: true

class Order < ApplicationRecord
  belongs_to :user
  belongs_to :haul

  has_many :items, through: :haul

  has_many :item_orders, -> { order(:item_id) }, dependent: :destroy, inverse_of: :order
  accepts_nested_attributes_for :item_orders

  validates :haul, uniqueness: { scope: :user_id, message: 'already has an order from you' }
  validate :haul_accepting_orders

  # Adds a zero-quantity line for each item on the haul that this order
  # doesn't have yet, e.g. items the Hauler added after the order was placed.
  def build_missing_item_orders
    ordered_item_ids = item_orders.map(&:item_id)
    haul.items.order(:id).each do |item|
      item_orders.build(item:, quantity: 0) unless ordered_item_ids.include?(item.id)
    end
    self
  end

  private

  def haul_accepting_orders
    return if haul.nil?

    if haul.draft?
      errors.add(:haul, 'is not open for orders yet')
    elsif haul.closed?
      errors.add(:haul, 'is closed for orders')
    end
  end
end
