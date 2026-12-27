# frozen_string_literal: true

# How amounts of a Product are written everywhere, without trailing zeros:
# 1.0 -> "1", 0.500 -> "0.5", 2.125 -> "2.125".
module Units
  def self.format(amount)
    ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 3, strip_insignificant_zeros: true)
  end
end
