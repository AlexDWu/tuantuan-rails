# frozen_string_literal: true

require 'test_helper'

class ItemOrderTest < ActiveSupport::TestCase
  setup do
    @line = item_orders(:alice_bok_choy) # bok choy, max 5
  end

  test 'quantity cannot be negative' do
    @line.quantity = -1

    assert_not @line.valid?
    assert_includes @line.errors.attribute_names, :quantity
  end

  test 'quantity cannot exceed the item max' do
    @line.quantity = 6

    assert_not @line.valid?
    assert_includes @line.errors[:quantity], 'must be less than or equal to 5'
  end

  test 'quantity can equal the item max' do
    @line.quantity = 5

    assert_predicate @line, :valid?
  end

  test 'quantity has no upper limit when the item has no max' do
    line = ItemOrder.new(order: Order.new(haul: hauls(:upcoming)), item: items(:honey), quantity: 100)
    line.validate

    assert_empty line.errors[:quantity]
  end

  test 'a blank quantity counts as zero' do
    @line.quantity = ''

    assert_equal 0, @line.quantity
    assert_predicate @line, :valid?
  end

  test 'the item must belong to the order’s haul' do
    @line.item = items(:melon)

    assert_not @line.valid?
    assert_includes @line.errors[:item], 'is not part of this haul'
  end
end
