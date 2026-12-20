# frozen_string_literal: true

# One line of an Order: a quantity of a Product's Size, at the unit price the
# Size had when it was ordered. The Size may be blank for a custom line added
# by the Crew, whose quantity is then in Product units.
class OrderLine < ApplicationRecord
  belongs_to :order
  belongs_to :product
  belongs_to :size, optional: true

  validates :quantity, numericality: { greater_than_or_equal_to: 0 }
  # Customers order whole Sizes; only the Crew can enter part of one.
  validates :quantity, numericality: { only_integer: true }, on: :customer
  validates :unit_price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :product_belongs_to_order_haul
  validate :size_belongs_to_product
  validate :size_unchanged

  before_validation :take_product_and_price_from_size

  normalizes :note, with: ->(note) { note.strip.presence }

  # A Customer clearing the field means they want none.
  def quantity=(value)
    super(value.presence || 0)
  end

  # The unit price in dollars, as the Crew types it ("25" or "24.50").
  def unit_price
    unit_price_cents && format('%.2f', unit_price_cents / 100.0)
  end

  def unit_price=(dollars)
    self.unit_price_cents = dollars.presence && (BigDecimal(dollars.to_s.delete('$, ')) * 100).round
  rescue ArgumentError
    self.unit_price_cents = nil
  end

  # How much of the Product this line uses.
  def units
    quantity * (size&.units || 1)
  end

  def total_cents
    (quantity * unit_price_cents.to_i).round
  end

  private

  # The price is copied once, when the line is first ordered, so later price
  # changes don't alter Orders already placed. The Crew can give a new line
  # a price of their own.
  def take_product_and_price_from_size
    return if size.nil?

    self.product ||= size.product
    self.unit_price_cents = size.price_cents if new_record? && !unit_price_cents_changed?
  end

  def product_belongs_to_order_haul
    return if product.nil? || order.nil?

    errors.add(:product, 'is not part of this haul') if product.haul_id != order.haul_id
  end

  def size_belongs_to_product
    return if size.nil? || product.nil?

    errors.add(:size, 'is not a Size of this Product') if size.product_id != product_id
  end

  # The price was copied from this Size, so a line can't switch to another.
  def size_unchanged
    errors.add(:size, "can't be changed") if persisted? && size_id_changed?
  end
end
