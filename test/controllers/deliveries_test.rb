# frozen_string_literal: true

require 'test_helper'

# Delivery (ADR 0004): a Haul offers Delivery on a chosen date, and a Customer
# choosing it joins their Delivery Hand-off for that date. The fee belongs to
# the Delivery, not the Order: one fee however many Hauls' Orders are in it.
# Jenny's flat delivery fee is $5. Both of this week's Hauls deliver on
# Saturday in these tests.
class DeliveriesTest < ActionDispatch::IntegrationTest
  setup do
    @saturday = hauls(:produce).cutoff.to_date + 1
    hauls(:produce).update!(delivery_on: @saturday)
    hauls(:midweek).update!(delivery_on: @saturday)
  end

  test 'one delivery fee per Delivery across two Hauls' do
    sign_in_as users(:alice)

    post orders_path, params: order_params(hauls(:midweek), delivery_address: '12 Elm St, Gilroy')
    patch order_path(orders(:alice_produce)), params: { order: { hand_off_method: delivery_key } }
    get orders_path

    # Farm produce $12.50 + Midweek persimmons $3 + one $5 fee.
    assert_includes deliveries_on_page, [['Farm produce', 'Midweek persimmons'], '$5.00', '$20.50']
  end

  test 'choosing Delivery asks for a delivery address' do
    sign_in_as users(:alice)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:midweek))
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Give a delivery address/
  end

  test 'the delivery address is given once and remembered' do
    sign_in_as users(:alice)
    post orders_path, params: order_params(hauls(:midweek), delivery_address: '12 Elm St, Gilroy')

    get edit_order_path(orders(:alice_produce))

    assert_select 'textarea[name=?]', 'order[delivery_address]', text: '12 Elm St, Gilroy'
    patch order_path(orders(:alice_produce)), params: { order: { hand_off_method: delivery_key } }

    assert_redirected_to edit_order_path(orders(:alice_produce))
    get orders_path

    assert_select '.hand-off.delivery', text: /12 Elm St, Gilroy/
  end

  test 'the Crew give a Customer their own delivery fee, including $0' do
    sign_in_as users(:lily)
    get edit_hauler_customer_membership_path(haulers(:jenny), customer_memberships(:bob_jenny))

    assert_select 'input[name=?][placeholder=?]', 'customer_membership[delivery_fee]', '5.00'
    patch hauler_customer_membership_path(haulers(:jenny), customer_memberships(:bob_jenny)),
          params: { customer_membership: { delivery_fee: '0' } }

    assert_redirected_to hauler_customer_memberships_path(haulers(:jenny))
    sign_in_as users(:bob)
    post orders_path, params: order_params(hauls(:midweek), delivery_address: '3 Oak Ave')
    get orders_path

    assert_equal [[['Midweek persimmons'], '$0.00', '$3.00']], deliveries_on_page
  end

  test 'a Customer with no fee of their own pays the Hauler’s flat fee, which the Owner sets' do
    customer_memberships(:bob_jenny).update!(delivery_fee: '2')
    sign_in_as users(:jenny)
    patch hauler_path(haulers(:jenny)), params: { hauler: { delivery_fee: '6.50' } }
    patch hauler_customer_membership_path(haulers(:jenny), customer_memberships(:bob_jenny)),
          params: { customer_membership: { delivery_fee: '' } }

    sign_in_as users(:bob)
    post orders_path, params: order_params(hauls(:midweek), delivery_address: '3 Oak Ave')
    get orders_path

    assert_equal [[['Midweek persimmons'], '$6.50', '$9.50']], deliveries_on_page
  end

  test 'only the Crew set a Customer’s delivery fee' do
    sign_in_as users(:bob)

    patch hauler_customer_membership_path(haulers(:jenny), customer_memberships(:bob_jenny)),
          params: { customer_membership: { delivery_fee: '0' } }

    assert_response :not_found
    assert_nil customer_memberships(:bob_jenny).reload.delivery_fee_cents
  end

  test 'the Crew choose whether a Haul offers Delivery, and on which date' do
    hauls(:midweek).update!(delivery_on: nil)
    sign_in_as users(:lily)

    patch haul_path(hauls(:midweek)), params: { haul: { delivery_on: @saturday.iso8601 } }

    assert_redirected_to haul_path(hauls(:midweek))
    sign_in_as users(:alice)
    get haul_link_path(hauls(:midweek))

    assert_select 'fieldset.pickups label', text: /Delivery · #{I18n.l(@saturday, format: :delivery)}/
    assert_select 'fieldset.pickups label', text: /Delivery fee \$5.00/
  end

  test 'the Crew’s list of a day’s Deliveries, with addresses, Orders and fees' do
    deliver(users(:alice), hauls(:midweek), address: '12 Elm St, Gilroy')
    deliver(users(:alice), hauls(:produce))
    deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:lily)

    get hauler_delivery_path(haulers(:jenny), @saturday.iso8601)

    assert_response :success
    assert_equal [['Alice', '12 Elm St, Gilroy', ['Farm produce', 'Midweek persimmons'], '$5.00', '$20.50'],
                  ['Bob', '3 Oak Ave', ['Midweek persimmons'], '$5.00', '$8.00']], deliveries_on_list
    assert_select '.hand-off .customer-name', text: /Bob\s+New/
    assert_select '.hand-off .customer-name', text: /Alice\s+New/, count: 0
  end

  test 'the Crew list upcoming Delivery days' do
    deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:lily)

    get hauler_deliveries_path(haulers(:jenny))

    assert_select 'a[href=?]', hauler_delivery_path(haulers(:jenny), @saturday.iso8601), text: /1 Delivery/
  end

  test 'the Crew change one Delivery’s fee as a one-off' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:lily)

    patch hand_off_delivery_fee_path(hand_off), params: { hand_off: { delivery_fee: '0' } }

    assert_redirected_to hauler_delivery_path(haulers(:jenny), @saturday.iso8601)
    follow_redirect!

    assert_equal [['Bob', '3 Oak Ave', ['Midweek persimmons'], '$0.00', '$3.00']], deliveries_on_list
    assert_nil customer_memberships(:bob_jenny).reload.delivery_fee_cents, 'Bob’s own fee is unchanged'
  end

  test 'Customers can’t change a Delivery’s fee or see the Delivery list' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:bob)

    patch hand_off_delivery_fee_path(hand_off), params: { hand_off: { delivery_fee: '0' } }

    assert_response :not_found
    assert_equal 500, hand_off.reload.delivery_fee_cents
    get hauler_delivery_path(haulers(:jenny), @saturday.iso8601)

    assert_response :not_found
  end

  test 'the Crew move an Order to Delivery after the Cutoff' do
    customer_memberships(:alice_jenny).update!(delivery_address: '12 Elm St, Gilroy')

    travel_to hauls(:produce).cutoff + 1.hour do
      sign_in_as users(:lily)
      patch haul_crew_order_path(hauls(:produce), orders(:alice_produce)),
            params: { order: { hand_off_method: delivery_key } }
    end

    assert_redirected_to edit_haul_crew_order_path(hauls(:produce), orders(:alice_produce))
    hand_off = orders(:alice_produce).reload.hand_off

    assert_equal [@saturday, 500, 1750], [hand_off.delivered_on, hand_off.delivery_fee_cents, hand_off.total_cents]
  end

  test 'a Delivery’s balance and Mark paid include the delivery fee' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:lily)
    get hauler_delivery_path(haulers(:jenny), @saturday.iso8601)

    # Midweek persimmons $3 + the $5 fee.
    assert_select '.hand-off .hand-off-balance', text: 'Owes $8.00'
    assert_select '.hand-off input[type=submit][value=?]', 'Mark paid $8.00'

    post hand_off_payments_path(hand_off), params: { payment: { method_note: 'Cash' } }

    assert_redirected_to hauler_delivery_path(haulers(:jenny), @saturday.iso8601)
    follow_redirect!

    assert_select '.notice', text: 'Bob paid $8.00.'
    assert_select '.hand-off .hand-off-balance', text: 'Paid'
    assert_equal [800], hand_off.payments.pluck(:amount_cents)
  end

  test 'a Delivery’s fee changed after it was paid shows as owed or credit' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    hand_off.mark_paid!
    sign_in_as users(:lily)

    patch hand_off_delivery_fee_path(hand_off), params: { hand_off: { delivery_fee: '0' } }
    follow_redirect!

    assert_select '.hand-off .hand-off-balance', text: 'Credit $5.00'
    get hauler_hand_offs_path(haulers(:jenny))

    assert_select '#credit .hand-off', text: /Bob.*Delivery.*Credit \$5\.00/m
  end

  test 'the unpaid list and Handed over include Deliveries' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    sign_in_as users(:lily)
    get hauler_hand_offs_path(haulers(:jenny))

    assert_select '#owing .hand-off', text: /Bob.*Delivery.*Owes \$8\.00/m
    patch hand_over_hand_off_path(hand_off)

    assert_redirected_to hauler_delivery_path(haulers(:jenny), @saturday.iso8601)
    assert_predicate hand_off.reload, :handed_over?
  end

  test 'a paid or handed-over Delivery stays when its last Order leaves, without its fee' do
    paid = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')
    paid.mark_paid!
    handed_over = deliver(users(:alice), hauls(:midweek), address: '12 Elm St, Gilroy')
    handed_over.hand_over!
    sign_in_as users(:lily)

    [paid, handed_over].each do |hand_off|
      order = hand_off.orders.sole
      patch haul_crew_order_path(order.haul, order),
            params: { order: { hand_off_method: "pickup-#{pickups(:saturday).id}" } }
    end

    assert_empty paid.reload.orders
    assert_equal [0, -800], [paid.total_cents, paid.balance_cents], 'Bob is owed back all he paid'
    assert_empty handed_over.reload.orders
  end

  test 'an unpaid Delivery goes when its last Order leaves' do
    hand_off = deliver(users(:bob), hauls(:midweek), address: '3 Oak Ave')

    patch order_path(hand_off.orders.sole), params: { order: { hand_off_method: "pickup-#{pickups(:saturday).id}" } }

    assert_not HandOff.exists?(hand_off.id)
  end

  private

  # `user` orders from `haul` for Delivery on Saturday; returns the Hand-off.
  def deliver(user, haul, address: nil)
    sign_in_as user
    order = user.orders.find_by(haul:)
    if order
      patch order_path(order), params: { order: { hand_off_method: delivery_key, delivery_address: address }.compact }
    else
      post orders_path, params: order_params(haul, delivery_address: address)
    end
    HandOff.find_by!(user:, delivered_on: @saturday)
  end

  # [Customer, address, Haul names, delivery fee, total] for each Delivery on
  # the Crew's list for a day.
  def deliveries_on_list
    css_select('.hand-off').map do |hand_off|
      fee = hand_off.at_css('.delivery-fee input[type=text]')['value']
      [text(hand_off, '.customer-name').delete_suffix(' New'), text(hand_off, '.delivery-address'),
       hand_off.css('.order-haul').map { |haul| haul.text.squish }, "$#{fee}", text(hand_off, '.hand-off-total')]
    end
  end

  def text(node, selector)
    node.at_css(selector).text.squish
  end

  def delivery_key
    "delivery-#{@saturday.iso8601}"
  end

  # One $3 bag of persimmons from Midweek, or one $3 bunch of bok choy from
  # Farm produce, for Delivery on Saturday.
  def order_params(haul, method: delivery_key, delivery_address: nil)
    size = haul == hauls(:midweek) ? sizes(:persimmons_bag) : sizes(:bok_choy_bunch)
    { order: { haul_id: haul.id, hand_off_method: method, delivery_address:,
               order_lines_attributes: { '0' => { size_id: size.id, quantity: 1 } } }.compact }
  end

  # [Haul names, delivery fee, total] for each Delivery on My Orders.
  def deliveries_on_page
    css_select('.hand-off.delivery').map do |hand_off|
      [hand_off.css('.order-haul').map { it.text.squish }, hand_off.at_css('.delivery-fee')&.text&.squish,
       hand_off.at_css('.hand-off-total').text.squish]
    end
  end
end
