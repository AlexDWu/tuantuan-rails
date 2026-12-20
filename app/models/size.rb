# frozen_string_literal: true

# One way a Product is sold, such as a full box for $45 or a half box for $25.
# `units` is how much of the Product's unit it uses (1 for a full box, 0.5 for
# a half box), so every Size counts towards the Product's one limit.
class Size < ApplicationRecord
  belongs_to :product
  has_many :order_lines, dependent: :restrict_with_error

  validates :name, presence: true
  validates :price_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :units, numericality: { greater_than: 0 }

  # The price in dollars, as typed into forms ("45" or "24.50").
  def price
    price_cents && format('%.2f', price_cents / 100.0)
  end

  def price=(dollars)
    self.price_cents = dollars.presence && (BigDecimal(dollars.to_s.delete('$, ')) * 100).round
  rescue ArgumentError
    self.price_cents = nil
  end
end
