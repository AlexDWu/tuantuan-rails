# frozen_string_literal: true

require 'test_helper'

# The Crew's table of every Order in one Haul.
class HaulOrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
  end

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

  test 'haul orders table marks New Customers, like the Crew’s other lists' do
    sign_in_as users(:jenny)
    get haul_orders_path(@haul)

    assert_select 'tbody tr td:first-child', text: /Bob\s+New/
    assert_select 'tbody tr td:first-child', text: /Alice/ do |cell|
      assert_no_match(/New/, cell.text)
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

  private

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
