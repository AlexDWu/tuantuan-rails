# frozen_string_literal: true

# Money is stored as integer cents (`<name>_cents`) and typed in forms as
# dollars. `dollar_amount :delivery_fee` adds `delivery_fee` ("5.00") and
# `delivery_fee=` ("$5", "5.00", or blank for nil).
module DollarAmount
  extend ActiveSupport::Concern

  class_methods do
    def dollar_amount(name)
      define_method(name) do
        cents = public_send(:"#{name}_cents")
        cents && format('%.2f', cents / 100.0)
      end

      define_method(:"#{name}=") do |dollars|
        public_send(:"#{name}_cents=", dollars.presence && (BigDecimal(dollars.to_s.delete('$, ')) * 100).round)
      rescue ArgumentError
        public_send(:"#{name}_cents=", dollars) # not a number: left for validation to refuse
      end
    end
  end
end
