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

    assert_not order.update(order_lines_attributes: [{ id: order_lines(:alice_melon).id, quantity: 2 }])
    assert_equal 1, order_lines(:alice_melon).reload.quantity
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

  test 'adds zero-quantity lines for haul Sizes the order is missing' do
    order = orders(:bob_produce)

    order.build_missing_order_lines

    quantities = order.order_lines.to_h { |line| [line.size, line.quantity] }

    assert_equal({ sizes(:bok_choy_bunch) => 4, sizes(:eggs_dozen) => 0,
                   sizes(:lychees_full_box) => 1, sizes(:lychees_half_box) => 1 }, quantities)
  end

  test 'builds a line for every haul Size on a new order' do
    order = Order.new(user: users(:jenny), haul: hauls(:produce))

    order.build_missing_order_lines

    expected = %i[bok_choy_bunch eggs_dozen lychees_full_box lychees_half_box].map { |name| sizes(name) }

    assert_equal expected.sort_by(&:id), order.order_lines.map(&:size).sort_by(&:id)
  end
end
