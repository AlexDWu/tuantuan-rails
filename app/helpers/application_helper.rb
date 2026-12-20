# frozen_string_literal: true

module ApplicationHelper
  # 4500 -> "$45.00"
  def money(cents)
    number_to_currency(cents / 100.0)
  end

  # Product units without trailing zeros: 1.0 -> "1", 0.500 -> "0.5"
  def units(amount)
    number_with_precision(amount, precision: 3, strip_insignificant_zeros: true)
  end
end
