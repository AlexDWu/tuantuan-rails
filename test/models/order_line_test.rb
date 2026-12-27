# frozen_string_literal: true

require 'test_helper'

class OrderLineTest < ActiveSupport::TestCase
  test 'a blank quantity counts as zero' do
    line = order_lines(:alice_bok_choy)
    line.quantity = ''

    assert_equal 0, line.quantity
  end

  test 'the Crew can enter part of a Size; Customers can’t' do
    line = order_lines(:alice_bok_choy)
    line.quantity = '0.5'

    assert_predicate line, :valid?
    assert_not line.valid?(:customer)
  end

  test 'a line without a Size counts its quantity in Product units' do
    line = OrderLine.new(order: orders(:alice_produce), product: products(:lychees),
                         quantity: 0.5, unit_price_cents: 2000)

    assert_predicate line, :valid?
    assert_equal 0.5, line.units
    assert_equal 1000, line.total_cents
  end
end
