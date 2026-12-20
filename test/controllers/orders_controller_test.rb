# frozen_string_literal: true

require 'test_helper'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
  end

  # Haul orders table (Hauler view)

  test 'haul orders table shows 0 for items added after an order was placed' do
    sign_in_as users(:jenny)
    get haul_orders_path(@haul)

    assert_response :success
    assert_select 'tr', text: /Bob/ do
      assert_select 'td', text: '4'
      assert_select 'td', text: '0'
    end
  end

  test 'haul orders table runs the same number of queries however many orders there are' do
    sign_in_as users(:jenny)
    get haul_orders_path(@haul) # warm up
    with_two_orders = count_queries { get haul_orders_path(@haul) }

    carol = User.create!(phone: '+14155550104', name: 'Carol')
    order = Order.create!(user: carol, haul: @haul)
    order.item_orders.create!(item: items(:bok_choy), quantity: 1)
    with_three_orders = count_queries { get haul_orders_path(@haul) }

    assert_equal with_two_orders, with_three_orders
  end

  test 'haul orders table is not found for someone else’s haul' do
    sign_in_as users(:alice)
    get haul_orders_path(@haul)

    assert_response :not_found
  end

  # Customer orders

  test 'lists the Customer’s orders' do
    sign_in_as users(:alice)
    get orders_path

    assert_response :success
    assert_select 'li', text: /Farm produce/
  end

  test 'edit shows lines for items added after the order was placed' do
    sign_in_as users(:bob)
    get edit_order_path(orders(:bob_produce))

    assert_response :success
    assert_select 'input[type=hidden][value=?]', items(:eggs).id.to_s
  end

  test 'edit is not found for someone else’s order' do
    sign_in_as users(:bob)
    get edit_order_path(orders(:alice_produce))

    assert_response :not_found
  end

  test 'creates an order' do
    sign_in_as users(:jenny)

    assert_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, items(:bok_choy) => 2, items(:eggs) => 0)
    end

    order = Order.last

    assert_redirected_to edit_order_path(order)
    assert_equal users(:jenny), order.user
    assert_equal 2, order.item_orders.find_by(item: items(:bok_choy)).quantity
  end

  test 'rejects a quantity over the item max' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, items(:bok_choy) => 6)
    end
    assert_response :unprocessable_content
  end

  test 'rejects a negative quantity' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, items(:bok_choy) => -1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects an item from a different haul' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, items(:melon) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects an order on a draft haul' do
    sign_in_as users(:bob)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:upcoming), items(:honey) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects an order after the close time' do
    sign_in_as users(:bob)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:closed), items(:melon) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects a second order on the same haul' do
    sign_in_as users(:alice)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, items(:bok_choy) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'updates quantities' do
    sign_in_as users(:alice)
    line = item_orders(:alice_bok_choy)

    patch order_path(orders(:alice_produce)), params: {
      order: { item_orders_attributes: { '0' => { id: line.id, quantity: 3 } } }
    }

    assert_redirected_to edit_order_path(orders(:alice_produce))
    assert_equal 3, line.reload.quantity
  end

  test 'adds a line for a newly added item on update' do
    sign_in_as users(:bob)

    patch order_path(orders(:bob_produce)), params: {
      order: { item_orders_attributes: { '0' => { item_id: items(:eggs).id, quantity: 2 } } }
    }

    assert_redirected_to edit_order_path(orders(:bob_produce))
    assert_equal 2, orders(:bob_produce).item_orders.find_by(item: items(:eggs)).quantity
  end

  test 'rejects an update over the item max' do
    sign_in_as users(:alice)
    line = item_orders(:alice_bok_choy)

    patch order_path(orders(:alice_produce)), params: {
      order: { item_orders_attributes: { '0' => { id: line.id, quantity: 9 } } }
    }

    assert_response :unprocessable_content
    assert_equal 2, line.reload.quantity
  end

  test 'rejects an update after the close time' do
    sign_in_as users(:alice)
    line = item_orders(:alice_melon)

    patch order_path(orders(:alice_closed)), params: {
      order: { item_orders_attributes: { '0' => { id: line.id, quantity: 2 } } }
    }

    assert_response :unprocessable_content
    assert_equal 1, line.reload.quantity
  end

  test 'cannot move an order to another haul' do
    sign_in_as users(:alice)

    patch order_path(orders(:alice_produce)), params: { order: { haul_id: hauls(:upcoming).id } }

    assert_equal hauls(:produce), orders(:alice_produce).reload.haul
  end

  private

  def order_params(haul, quantities)
    lines = quantities.each_with_index.to_h do |(item, quantity), index|
      [index.to_s, { item_id: item.id, quantity: quantity }]
    end
    { order: { haul_id: haul.id, item_orders_attributes: lines } }
  end

  # Counts cached queries too: the query cache carries over between requests in tests.
  def count_queries(&)
    count = 0
    counter = lambda do |*, payload|
      count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION])
    end
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end
end
