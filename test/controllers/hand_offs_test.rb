# frozen_string_literal: true

require 'test_helper'

# Customers choose one of the Pickups a Haul offers, and each Order joins the
# Customer's Hand-off at that Pickup. Saturday night at the usual spot is
# offered by both Farm produce and Midweek persimmons; Midweek also offers
# Jenny's home. Alice and Bob already collect their Farm produce Orders on
# Saturday.
class HandOffsTest < ActionDispatch::IntegrationTest
  test 'the order form offers only the Haul’s Pickups' do
    sign_in_as users(:alice)

    get haul_link_path(hauls(:midweek))

    assert_equal ['Jenny’s home', 'Usual spot'], offered_pickups.map { it.split(' · ').first }.sort
  end

  test 'refuses a Pickup the Haul doesn’t offer' do
    sign_in_as users(:alice)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:midweek), pickups(:last_saturday))
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Choose one of the Pickups this Haul offers/
  end

  test 'asks for a Pickup when the Haul offers more than one' do
    sign_in_as users(:alice)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:midweek), nil)
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Choose a Pickup/
  end

  test 'a Haul offering one Pickup sends every Order there' do
    sign_in_as users(:lily)

    post orders_path, params: order_params(hauls(:produce), nil)
    follow_redirect!

    assert_select 'fieldset.pickups input[type=radio][checked]', count: 1
    get orders_path

    assert_equal [['Usual spot', ['Farm produce'], '$3.00']], hand_offs_on_page
  end

  test 'Orders from two Hauls going to the same Pickup are one Hand-off with one total' do
    sign_in_as users(:alice)

    post orders_path, params: order_params(hauls(:midweek), pickups(:saturday))
    get orders_path

    # Farm produce $12.50 + Midweek persimmons' one bunch of $3.
    assert_includes hand_offs_on_page, ['Usual spot', ['Farm produce', 'Midweek persimmons'], '$15.50']
    assert_equal 1, HandOff.where(user: users(:alice), pickup: pickups(:saturday)).count
  end

  test 'choosing another Pickup moves the Order to that Hand-off' do
    sign_in_as users(:lily)
    post orders_path, params: order_params(hauls(:midweek), pickups(:saturday))
    order = users(:lily).orders.last

    patch order_path(order), params: { order: { hand_off_method: "pickup-#{pickups(:midweek_home).id}" } }

    assert_redirected_to edit_order_path(order)
    get orders_path

    assert_equal [['Jenny’s home', ['Midweek persimmons'], '$3.00']], hand_offs_on_page
  end

  test 'a closed Haul’s page shows where the Customer collects their Order' do
    sign_in_as users(:alice)

    get haul_link_path(hauls(:closed))

    assert_select 'p', text: /Pickup: Usual spot/
  end

  test 'the Crew move an Order to another Pickup after the Cutoff' do
    hauls(:produce).pickups << pickups(:midweek_home)
    order = orders(:alice_produce)

    travel_to hauls(:produce).cutoff + 1.hour do
      sign_in_as users(:lily)
      get edit_haul_crew_order_path(hauls(:produce), order)

      assert_select 'fieldset.pickups input[type=radio][checked][value=?]', "pickup-#{pickups(:saturday).id}"

      patch haul_crew_order_path(hauls(:produce), order),
            params: { order: { hand_off_method: "pickup-#{pickups(:midweek_home).id}" } }
    end

    assert_redirected_to edit_haul_crew_order_path(hauls(:produce), order)
    order.reload

    assert_equal pickups(:midweek_home), order.hand_off.pickup
    assert order.changed_by_crew_at, 'a Pickup change is a change by the Crew'
    assert_not HandOff.exists?(ActiveRecord::FixtureSet.identify(:alice_saturday)), 'the emptied Hand-off is gone'
  end

  test 'the Crew can only choose a Pickup the Haul offers' do
    sign_in_as users(:lily)

    patch haul_crew_order_path(hauls(:produce), orders(:alice_produce)),
          params: { order: { hand_off_method: "pickup-#{pickups(:midweek_home).id}" } }

    assert_response :unprocessable_content
    assert_equal hand_offs(:alice_saturday), orders(:alice_produce).reload.hand_off
  end

  test 'the Crew can change an Order with no Pickup without choosing one' do
    order = Order.new(user: users(:lily), haul: hauls(:midweek))
    order.save!(validate: false)
    sign_in_as users(:jenny)

    patch haul_crew_order_path(hauls(:midweek), order), params: { order: { note: 'Paid in advance' } }

    assert_redirected_to edit_haul_crew_order_path(hauls(:midweek), order)
    assert_equal 'Paid in advance', order.reload.note
    assert_nil order.hand_off
  end

  private

  # One $3 bag of persimmons from Midweek, or one $3 bunch of bok choy from
  # Farm produce.
  def order_params(haul, pickup)
    size = haul == hauls(:midweek) ? sizes(:persimmons_bag) : sizes(:bok_choy_bunch)
    { order: { haul_id: haul.id, hand_off_method: pickup && "pickup-#{pickup.id}",
               order_lines_attributes: { '0' => { size_id: size.id, quantity: 1 } } } }
  end

  # [Pickup name, Haul names, total] for each Hand-off on My Orders.
  def hand_offs_on_page
    css_select('.hand-off').map do |hand_off|
      [hand_off.at_css('h2 .pickup-name').text.squish, hand_off.css('.order-haul').map { it.text.squish },
       hand_off.at_css('.hand-off-total').text.squish]
    end
  end

  def offered_pickups
    css_select('fieldset.pickups label').map { |label| label.text.squish }
  end
end
