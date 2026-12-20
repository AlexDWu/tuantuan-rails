# frozen_string_literal: true

require 'test_helper'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
  end

  # Haul orders table (Hauler view)

  test 'haul orders table shows 0 for Products added after an order was placed' do
    sign_in_as users(:jenny)
    get haul_orders_path(@haul)

    assert_response :success
    assert_select 'th', text: 'Lychees (Half box)'
    assert_select 'tr', text: /Bob/ do
      assert_select 'td', text: '4'
      assert_select 'td', text: '0'
      assert_select 'td', text: '$82.00' # 4 × $3 + $45 + $25
    end
  end

  test 'haul orders table runs the same number of queries however many orders there are' do
    sign_in_as users(:jenny)
    get haul_orders_path(@haul) # warm up
    with_two_orders = count_queries { get haul_orders_path(@haul) }

    carol = User.create!(phone: '+14155550104', name: 'Carol')
    order = Order.create!(user: carol, haul: @haul)
    order.order_lines.create!(size: sizes(:bok_choy_bunch), quantity: 1)
    with_three_orders = count_queries { get haul_orders_path(@haul) }

    assert_equal with_two_orders, with_three_orders
  end

  test 'haul orders table is not found for someone else’s haul' do
    sign_in_as users(:alice)
    get haul_orders_path(@haul)

    assert_response :not_found
  end

  # Customer orders

  test 'lists the Customer’s orders with their totals' do
    sign_in_as users(:alice)
    get orders_path

    assert_response :success
    assert_select 'li', text: /Farm produce.*\$12\.50/m # 2 × $3 + $6.50
  end

  test 'edit shows every Size with its price, including Products added after the order was placed' do
    sign_in_as users(:alice)
    get edit_order_path(orders(:alice_produce))

    assert_response :success
    assert_select '.card', text: /Lychees/ do
      assert_select 'label', text: /Full box\s+\$45\.00/
      assert_select 'label', text: /Half box\s+\$25\.00/
    end
    assert_select 'input[type=hidden][name*=size_id][value=?]', sizes(:lychees_half_box).id.to_s
    assert_select '[data-order-total-target=total]', text: '$12.50'
  end

  test 'edit is not found for someone else’s order' do
    sign_in_as users(:bob)
    get edit_order_path(orders(:alice_produce))

    assert_response :not_found
  end

  test 'orders a full box and a half box at the Sizes’ prices' do
    sign_in_as users(:jenny)

    assert_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:lychees_full_box) => 1, sizes(:lychees_half_box) => 1,
                                                    sizes(:eggs_dozen) => 0)
    end

    order = Order.last

    assert_redirected_to edit_order_path(order)
    assert_equal users(:jenny), order.user
    assert_equal({ 'Full box' => [1, 4500], 'Half box' => [1, 2500] },
                 order.order_lines.to_h { |line| [line.size.name, [line.quantity, line.unit_price_cents]] })

    follow_redirect!

    assert_select '[data-order-total-target=total]', text: '$70.00'
  end

  test 'keeps the price the Customer ordered at when the Hauler changes it later' do
    sign_in_as users(:jenny)
    patch haul_product_path(@haul, products(:lychees)), params: { product: { sizes_attributes: {
      '0' => { id: sizes(:lychees_full_box).id, price: '60' }
    } } }

    sign_in_as users(:bob) # ordered a full box at $45 before the change
    line = order_lines(:bob_lychees_full)
    patch order_path(orders(:bob_produce)), params: {
      order: { order_lines_attributes: { '0' => { id: line.id, quantity: 2 } } }
    }

    assert_equal [2, 4500], [line.reload.quantity, line.unit_price_cents]
    follow_redirect!

    assert_select '.card', text: /Lychees/ do
      assert_select 'label', text: /Full box\s+\$45\.00/
    end

    sign_in_as users(:alice) # orders after the change
    patch order_path(orders(:alice_produce)), params: {
      order: { order_lines_attributes: { '0' => { size_id: sizes(:lychees_full_box).id, quantity: 1 } } }
    }

    assert_equal 6000, orders(:alice_produce).order_lines.find_by!(size: sizes(:lychees_full_box)).unit_price_cents
  end

  test 'a line cannot switch to a cheaper Size and keep its price' do
    sign_in_as users(:bob)
    line = order_lines(:bob_lychees_half)

    patch order_path(orders(:bob_produce)), params: {
      order: { order_lines_attributes: { '0' => { id: line.id, size_id: sizes(:lychees_full_box).id, quantity: 1 } } }
    }

    assert_response :unprocessable_content
    assert_equal sizes(:lychees_half_box), line.reload.size
  end

  test 'a Customer orders whole numbers of a Size' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:lychees_full_box) => '0.5')
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /must be an integer/
  end

  test 'rejects a negative quantity' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:bok_choy_bunch) => -1)
    end
    assert_response :unprocessable_content
  end

  test 'setting a quantity to zero removes the line' do
    sign_in_as users(:alice)
    line = order_lines(:alice_eggs)

    patch order_path(orders(:alice_produce)), params: {
      order: { order_lines_attributes: { '0' => { id: line.id, quantity: '0' } } }
    }

    assert_redirected_to edit_order_path(orders(:alice_produce))
    assert_not OrderLine.exists?(line.id)
  end

  # Product limits: Lychees has 4 boxes. Bob has a full box and a half box (1.5).

  test 'counts a Product’s limit across all Orders, with half boxes as half' do
    sign_in_as users(:jenny)

    assert_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:lychees_full_box) => 2, sizes(:lychees_half_box) => 1)
    end
    assert_redirected_to edit_order_path(Order.last) # 1.5 + 2.5 = 4, exactly the limit
  end

  test 'refuses an order that would go over a Product’s limit across Orders' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:lychees_full_box) => 2, sizes(:lychees_half_box) => 2)
    end
    assert_response :unprocessable_content # 1.5 + 3 = 4.5
    assert_select '[role=alert]', text: /Only 2\.5 of Lychees left/
  end

  test 'a Customer’s own lines don’t count against their change' do
    sign_in_as users(:bob)

    patch order_path(orders(:bob_produce)), params: {
      order: { order_lines_attributes: { '0' => { id: order_lines(:bob_lychees_full).id, quantity: 3 },
                                         '1' => { id: order_lines(:bob_lychees_half).id, quantity: 2 } } }
    }

    assert_redirected_to edit_order_path(orders(:bob_produce)) # 3 + 1 = 4
  end

  test 'refuses an update that would go over a Product’s limit' do
    sign_in_as users(:alice)

    patch order_path(orders(:alice_produce)), params: {
      order: { order_lines_attributes: { '0' => { size_id: sizes(:lychees_full_box).id, quantity: 3 } } }
    }

    assert_response :unprocessable_content # 1.5 + 3 = 4.5
    assert_not orders(:alice_produce).order_lines.exists?(size: sizes(:lychees_full_box))
  end

  test 'shows how much of a limited Product is left' do
    sign_in_as users(:alice)
    get edit_order_path(orders(:alice_produce))

    assert_select '.card', text: /Lychees/ do
      assert_select 'span', text: '2.5 left'
    end
  end

  test 'rejects a Size from a different haul' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:melon_whole) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects an order on a draft haul' do
    sign_in_as users(:bob)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:upcoming), sizes(:honey_jar) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects an order after the close time' do
    sign_in_as users(:bob)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:closed), sizes(:melon_whole) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'rejects a second order on the same haul' do
    sign_in_as users(:alice)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(@haul, sizes(:bok_choy_bunch) => 1)
    end
    assert_response :unprocessable_content
  end

  test 'updates quantities' do
    sign_in_as users(:alice)
    line = order_lines(:alice_bok_choy)

    patch order_path(orders(:alice_produce)), params: {
      order: { order_lines_attributes: { '0' => { id: line.id, quantity: 3 } } }
    }

    assert_redirected_to edit_order_path(orders(:alice_produce))
    assert_equal 3, line.reload.quantity
  end

  test 'adds a line for a newly added Product on update' do
    sign_in_as users(:bob)

    patch order_path(orders(:bob_produce)), params: {
      order: { order_lines_attributes: { '0' => { size_id: sizes(:eggs_dozen).id, quantity: 2 } } }
    }

    assert_redirected_to edit_order_path(orders(:bob_produce))
    assert_equal 2, orders(:bob_produce).order_lines.find_by(size: sizes(:eggs_dozen)).quantity
  end

  test 'rejects an update after the close time' do
    sign_in_as users(:alice)
    line = order_lines(:alice_melon)

    patch order_path(orders(:alice_closed)), params: {
      order: { order_lines_attributes: { '0' => { id: line.id, quantity: 2 } } }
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
    lines = quantities.each_with_index.to_h do |(size, quantity), index|
      [index.to_s, { size_id: size.id, quantity: quantity }]
    end
    { order: { haul_id: haul.id, order_lines_attributes: lines } }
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
