# frozen_string_literal: true

require 'test_helper'

# Saturday night: the Crew mark Hand-offs handed over and paid (ADR 0007).
# Alice collected last Saturday and paid; Bob, who is New, collects this
# Saturday for the first time.
class HandingOverTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
  end

  test 'handing over a New Customer’s Hand-off makes them no longer New' do
    sign_in_as users(:lily)
    get hauler_customer_memberships_path(@hauler)

    assert_select '#customers li', text: /Bob\s+New/

    patch hand_over_hand_off_path(hand_offs(:bob_saturday))

    assert_redirected_to pickup_path(pickups(:saturday))
    get hauler_customer_memberships_path(@hauler)

    assert_select '#customers li', text: /Bob/
    assert_select '#customers li', text: /New/, count: 0
  end

  test 'undoing a mis-tapped Handed over makes the Customer New again' do
    sign_in_as users(:lily)
    patch hand_over_hand_off_path(hand_offs(:bob_saturday))
    follow_redirect!

    assert_select '.hand-off', text: /Bob.*Handed over/m
    assert_select 'form[action=?] button', undo_hand_over_hand_off_path(hand_offs(:bob_saturday)), text: 'Undo'

    patch undo_hand_over_hand_off_path(hand_offs(:bob_saturday))

    assert_redirected_to pickup_path(pickups(:saturday))
    follow_redirect!

    assert_select '.notice', text: 'Bob not handed over yet.'
    assert_not hand_offs(:bob_saturday).reload.handed_over?
    assert_select '.hand-off', text: /Bob\s+New/
    get hauler_customer_memberships_path(@hauler)

    assert_select '#customers li', text: /Bob\s+New/
  end

  test 'Mark paid records a Payment for the balance, with an optional method' do
    sign_in_as users(:jenny)
    get pickup_path(pickups(:saturday))

    assert_equal ['Alice', '$12.50', 'Owes $12.50'], hand_off_on_page('Alice')

    travel_to Time.zone.local(2026, 12, 19, 20) do
      post hand_off_payments_path(hand_offs(:alice_saturday)), params: { payment: { method_note: 'WeChat Pay' } }
    end

    assert_redirected_to pickup_path(pickups(:saturday))
    follow_redirect!

    assert_select '.notice', text: 'Alice paid $12.50.'
    assert_equal ['Alice', '$12.50', 'Paid'], hand_off_on_page('Alice')
    assert_select '.hand-off', text: /Alice.*\$12\.50 on Dec 19 · WeChat Pay/m
  end

  test 'marking paid again with nothing owed records nothing' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Payment.count } do
      post hand_off_payments_path(hand_offs(:alice_last_saturday))
    end
    assert_redirected_to pickup_path(pickups(:last_saturday))
  end

  test 'a Hand-off changed after it was paid shows the difference owed' do
    hand_off = hand_offs(:alice_saturday)
    hand_off.mark_paid!
    sign_in_as users(:lily)

    # A third bunch of bok choy ($3) after Alice paid $12.50.
    change_line order_lines(:alice_bok_choy), quantity: 3
    get pickup_path(pickups(:saturday))

    assert_equal ['Alice', '$15.50', 'Owes $3.00'], hand_off_on_page('Alice')

    post hand_off_payments_path(hand_off)
    follow_redirect!

    assert_select '.notice', text: 'Alice paid $3.00.'
    assert_equal ['Alice', '$15.50', 'Paid'], hand_off_on_page('Alice')
  end

  test 'a Hand-off changed after it was paid shows credit when it costs less' do
    hand_offs(:alice_saturday).mark_paid!
    sign_in_as users(:lily)

    # The eggs ($6.50) didn't come after all.
    change_line order_lines(:alice_eggs), quantity: 0
    get pickup_path(pickups(:saturday))

    assert_equal ['Alice', '$6.00', 'Credit $6.50'], hand_off_on_page('Alice')
    assert_select '.hand-off', text: /Alice.*Mark paid/m, count: 0
  end

  test 'the unpaid list shows every Hand-off still owing, from any week' do
    # Bob collected a melon last Saturday and hasn't paid for it.
    Order.new(user: users(:bob), haul: hauls(:closed), hand_off_method: "pickup-#{pickups(:last_saturday).id}",
              order_lines_attributes: [{ size: sizes(:melon_whole), product: products(:melon), quantity: 1,
                                         unit_price_cents: 800 }]).save_as_crew
    hand_offs(:bob_saturday).mark_paid!
    sign_in_as users(:lily)

    get hauler_hand_offs_path(@hauler)

    assert_response :success
    owing = css_select('#owing .hand-off').map do |hand_off|
      %w[.customer-name .pickup-name .hand-off-balance].map { hand_off.at_css(it).text.squish }
    end

    assert_equal [['Bob', 'Usual spot', 'Owes $8.00'], ['Alice', 'Usual spot', 'Owes $12.50']], owing
    assert_select '#owing .hand-off', text: /Alice.*#{I18n.l(pickups(:saturday).starts_at, format: :pickup)}/m
  end

  test 'only the Crew see the unpaid list and record Hand-offs' do
    sign_in_as users(:alice)

    get hauler_hand_offs_path(@hauler)

    assert_response :not_found
    patch hand_over_hand_off_path(hand_offs(:alice_saturday))

    assert_response :not_found
    patch undo_hand_over_hand_off_path(hand_offs(:alice_last_saturday))

    assert_response :not_found
    assert_predicate hand_offs(:alice_last_saturday).reload, :handed_over?
    post hand_off_payments_path(hand_offs(:alice_saturday))

    assert_response :not_found
    assert_not hand_offs(:alice_saturday).reload.handed_over?
    assert_empty hand_offs(:alice_saturday).payments
  end

  test 'Customers see on My Orders what they’ve paid and what they still owe' do
    sign_in_as users(:alice)
    get orders_path

    assert_equal ['$12.50', 'Owes $12.50'], my_hand_off('Usual spot', 0)
    assert_equal ['$8.00', 'Paid'], my_hand_off('Usual spot', 1)

    hand_offs(:alice_saturday).mark_paid!
    order_lines(:alice_bok_choy).update!(quantity: 3) # a third $3 bunch, added by the Crew
    get orders_path

    assert_equal ['$15.50', 'Owes $3.00'], my_hand_off('Usual spot', 0)
    assert_select '.hand-off form', count: 0
  end

  private

  # [total, balance] of the nth Hand-off at `pickup_name` on My Orders.
  def my_hand_off(pickup_name, index)
    hand_off = css_select('.hand-off').select { it.at_css('.pickup-name').text.include?(pickup_name) }[index]
    [hand_off.at_css('.hand-off-total').text.squish, hand_off.at_css('.hand-off-balance').text.squish]
  end

  def change_line(line, quantity:)
    patch haul_crew_order_path(line.order.haul, line.order),
          params: { order: { order_lines_attributes: { '0' => { id: line.id, quantity: } } } }

    assert_redirected_to edit_haul_crew_order_path(line.order.haul, line.order)
  end

  # [name, total, balance] for the Customer's Hand-off on a Pickup's list.
  def hand_off_on_page(name)
    hand_off = css_select('.hand-off').find { it.at_css('.customer-name').text.include?(name) }
    [hand_off.at_css('.customer-name').text.squish.delete_suffix(' New'),
     hand_off.at_css('.hand-off-total').text.squish, hand_off.at_css('.hand-off-balance').text.squish]
  end
end
