# frozen_string_literal: true

require 'test_helper'

# Haulers and their Customers are on the US West Coast, so times the Crew type
# in, and the dates of Payments, are Pacific whatever the server's zone.
class PacificTimeTest < ActionDispatch::IntegrationTest
  PACIFIC = ActiveSupport::TimeZone['Pacific Time (US & Canada)']

  test 'a Cutoff entered as Friday 8:00 pm closes ordering at 8 pm Pacific' do
    haul = hauls(:produce)
    line = order_lines(:alice_bok_choy)

    travel_to PACIFIC.local(2026, 12, 17, 12) do
      sign_in_as users(:lily)
      patch haul_path(haul), params: { haul: { cutoff: '2026-12-18T20:00' } }
      get edit_haul_path(haul)

      assert_select 'input[name=?][value=?]', 'haul[cutoff]', '2026-12-18T20:00'

      sign_in_as users(:alice)
      get edit_order_path(orders(:alice_produce))

      assert_select '[data-cutoff]', text: /Cutoff\s+Fri, Dec 18, 8:00 PM/
    end

    travel_to PACIFIC.local(2026, 12, 18, 19, 59) do
      change_quantity(line, 3)

      assert_equal 3, line.reload.quantity
    end

    travel_to PACIFIC.local(2026, 12, 18, 20, 1) do
      change_quantity(line, 4)

      assert_response :unprocessable_content
      assert_equal 3, line.reload.quantity
    end
  end

  test 'a Pickup entered as Saturday 6:00 pm is at 6 pm Pacific' do
    travel_to PACIFIC.local(2026, 12, 17, 12) do
      sign_in_as users(:lily)
      post hauler_pickups_path(haulers(:jenny)),
           params: { pickup: { pickup_spot_id: pickup_spots(:usual_spot).id, starts_at: '2026-12-19T18:00' } }

      assert_equal PACIFIC.local(2026, 12, 19, 18), Pickup.last.starts_at
      get pickup_path(Pickup.last)

      assert_select 'p.text-lg', text: 'Sat Dec 19, 6:00 PM'
    end
  end

  test 'a Payment marked Saturday 9 pm Pacific is dated Saturday' do
    travel_to PACIFIC.local(2026, 12, 19, 21) do
      sign_in_as users(:jenny)
      post hand_off_payments_path(hand_offs(:alice_saturday))
    end

    assert_equal Date.new(2026, 12, 19), hand_offs(:alice_saturday).payments.last.paid_on
  end

  test 'the unpaid list puts a Saturday 6 pm Pickup before a Sunday Delivery' do
    pickups(:saturday).update!(starts_at: PACIFIC.local(2026, 12, 19, 18))
    hauls(:closed).update!(delivery_on: Date.new(2026, 12, 20))
    Order.new(user: users(:bob), haul: hauls(:closed), hand_off_method: 'delivery-2026-12-20',
              order_lines_attributes: [{ size: sizes(:melon_whole), product: products(:melon), quantity: 1,
                                         unit_price_cents: 800 }]).then { assert it.save_as_crew }
    sign_in_as users(:lily)

    get hauler_hand_offs_path(haulers(:jenny))

    places = css_select('#owing .hand-off').map do |hand_off|
      [hand_off.at_css('.customer-name').text.squish.delete_suffix(' New'), hand_off.at_css('.pickup-name').text.squish]
    end

    assert_equal [['Alice', 'Usual spot'], ['Bob', 'Usual spot'], %w[Bob Delivery]], places
  end

  private

  def change_quantity(line, quantity)
    patch order_path(line.order), params: { order: { order_lines_attributes: { '0' => { id: line.id, quantity: } } } }
  end
end
