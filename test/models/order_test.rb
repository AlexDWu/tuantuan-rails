# frozen_string_literal: true

require 'test_helper'

class OrderTest < ActiveSupport::TestCase
  test 'an order on an open haul before its close time is valid' do
    assert_predicate orders(:alice_produce), :valid?
  end

  test 'cannot be placed on a draft haul' do
    order = Order.new(user: users(:bob), haul: hauls(:upcoming))

    assert_not order.valid?
    assert_includes order.errors[:haul], 'is not open for orders yet'
  end

  test 'cannot be placed after the close time' do
    order = Order.new(user: users(:bob), haul: hauls(:closed))

    assert_not order.valid?
    assert_includes order.errors[:haul], 'is closed for orders'
  end

  test 'cannot be changed after the close time' do
    order = orders(:alice_closed)

    assert_not order.update(item_orders_attributes: [{ id: item_orders(:alice_melon).id, quantity: 2 }])
    assert_equal 1, item_orders(:alice_melon).reload.quantity
  end

  test 'a Customer can have only one order per haul' do
    order = Order.new(user: users(:alice), haul: hauls(:produce))

    assert_not order.valid?
    assert_includes order.errors[:haul], 'already has an order from you'
  end

  test 'the database rejects a second order per Customer per haul' do
    # Skipping validations is the point: only the unique index can stop this.
    # rubocop:disable-next Rails/SkipsModelValidations
    assert_raises(ActiveRecord::RecordNotUnique) do
      Order.insert_all!([{ user_id: users(:alice).id, haul_id: hauls(:produce).id }])
    end
  end

  test 'adds zero-quantity lines for haul items the order is missing' do
    order = orders(:bob_produce)

    order.build_missing_item_orders

    quantities = order.item_orders.to_h { |line| [line.item, line.quantity] }

    assert_equal({ items(:bok_choy) => 4, items(:eggs) => 0 }, quantities)
  end

  test 'builds a line for every haul item on a new order' do
    order = Order.new(user: users(:jenny), haul: hauls(:produce))

    order.build_missing_item_orders

    assert_equal [items(:bok_choy), items(:eggs)].sort_by(&:id), order.item_orders.map(&:item)
  end
end
