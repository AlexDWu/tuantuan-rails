# frozen_string_literal: true

module ApplicationHelper
  # 4500 -> "$45.00"
  def money(cents)
    number_to_currency(cents / 100.0)
  end

  # The "New" badge the Crew see by a New Customer's name (ADR 0006).
  def new_customer_badge
    tag.span('New', class: 'new-customer ml-1 rounded bg-amber-100 px-2 py-0.5 text-sm font-semibold text-amber-800')
  end

  # Product units without trailing zeros: 1.0 -> "1", 0.500 -> "0.5"
  def units(amount)
    number_with_precision(amount, precision: 3, strip_insignificant_zeros: true)
  end
end
