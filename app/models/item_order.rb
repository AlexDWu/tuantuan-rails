# frozen_string_literal: true

class ItemOrder < ApplicationRecord
  belongs_to :order
  belongs_to :item

  validates :quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :quantity, numericality: { less_than_or_equal_to: ->(line) { line.item.max_quantity } },
                       if: -> { item&.max_quantity }
  validate :item_belongs_to_order_haul

  # A Customer clearing the field means they want none.
  def quantity=(value)
    super(value.presence || 0)
  end

  private

  def item_belongs_to_order_haul
    return if item.nil? || order.nil?

    errors.add(:item, 'is not part of this haul') if item.haul_id != order.haul_id
  end
end
