# frozen_string_literal: true

require 'test_helper'

# The Crew keep Pickup spots, make Pickups from them, choose which Pickups
# each Haul offers, and work from a per-Pickup list of everyone collecting.
class PickupsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
  end

  test 'the Crew save a Pickup spot and make a Pickup from it' do
    sign_in_as users(:lily)

    post hauler_pickup_spots_path(@hauler),
         params: { pickup_spot: { name: 'Church lot', address: '1 Main St', notes: 'By the side door' } }

    assert_redirected_to hauler_pickups_path(@hauler)
    spot = @hauler.pickup_spots.find_by!(name: 'Church lot')

    post hauler_pickups_path(@hauler), params: { pickup: { pickup_spot_id: spot.id, starts_at: 5.days.from_now } }

    assert_redirected_to hauler_pickups_path(@hauler)
    follow_redirect!

    assert_select '.pickup', text: /Church lot/
    assert_select '.pickup-spot', text: /Church lot.*1 Main St.*By the side door/m
  end

  test 'the Crew edit a Pickup spot' do
    sign_in_as users(:jenny)

    patch pickup_spot_path(pickup_spots(:usual_spot)), params: { pickup_spot: { address: '10200 N Wolfe Rd' } }

    assert_redirected_to hauler_pickups_path(@hauler)
    assert_equal '10200 N Wolfe Rd', pickup_spots(:usual_spot).reload.address
  end

  test 'lists upcoming Pickups, not past ones' do
    sign_in_as users(:jenny)

    get hauler_pickups_path(@hauler)

    assert_select '.pickup', count: 2
    assert_select '.pickup', text: /Jenny’s home/
  end

  test 'a Pickup can’t use another Hauler’s spot' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Haul', link_name: 'alice')
    other.save!
    spot = other.pickup_spots.create!(name: 'Alice’s porch')
    sign_in_as users(:jenny)

    assert_no_difference -> { Pickup.count } do
      post hauler_pickups_path(@hauler), params: { pickup: { pickup_spot_id: spot.id, starts_at: 5.days.from_now } }
    end
  end

  test 'the Crew choose which Pickups a Haul offers' do
    sign_in_as users(:jenny)
    get edit_haul_path(hauls(:produce))

    assert_select 'input[type=checkbox][name=?][value=?][checked]', 'haul[pickup_ids][]', pickups(:saturday).id.to_s
    assert_select 'input[type=checkbox][value=?]', pickups(:last_saturday).id.to_s, count: 0 # past

    patch haul_path(hauls(:produce)), params: { haul: { pickup_ids: ['', pickups(:midweek_home).id] } }

    assert_redirected_to haul_path(hauls(:produce))
    assert_equal [pickups(:midweek_home)], hauls(:produce).pickups.to_a
  end

  test 'a Haul can’t offer another Hauler’s Pickup' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Haul', link_name: 'alice')
    other.save!
    pickup = other.pickup_spots.create!(name: 'Alice’s porch').pickups.create!(starts_at: 2.days.from_now)
    sign_in_as users(:jenny)

    patch haul_path(hauls(:produce)), params: { haul: { pickup_ids: [pickup.id] } }

    assert_not_includes hauls(:produce).pickups.reload, pickup
  end

  test 'the per-Pickup list shows everyone collecting there with all their Orders across Hauls' do
    sign_in_as users(:alice)
    post orders_path, params: { order: {
      haul_id: hauls(:midweek).id, hand_off_method: "pickup-#{pickups(:saturday).id}",
      order_lines_attributes: { '0' => { size_id: sizes(:persimmons_bag).id, quantity: 2 } }
    } }
    sign_in_as users(:lily)

    get pickup_path(pickups(:saturday))

    assert_response :success
    # $12.50 + 2 × $3. Bob has never collected, so he's marked New.
    assert_equal [['Alice', '$18.50'], ['Bob New', '$82.00']], hand_off_rows
    assert_select '.hand-off', text: /Alice/ do
      assert_select '.order', text: /Farm produce.*Bok choy, Bunch × 2/m
      assert_select '.order', text: /Farm produce.*Eggs, Dozen × 1/m
      assert_select '.order', text: /Midweek persimmons.*Persimmons, Bag × 2/m
    end
  end

  test 'the printable packing list shows each Customer’s lines' do
    sign_in_as users(:jenny)

    get pickup_packing_list_path(pickups(:saturday))

    assert_response :success
    assert_select '.packing-slip', count: 2
    assert_select '.packing-slip', text: /Bob/ do
      assert_select 'li', text: 'Lychees, Full box × 1'
      assert_select 'li', text: 'Lychees, Half box × 1'
    end
  end

  test 'only the Crew see Pickups and their lists' do
    sign_in_as users(:alice)

    [hauler_pickups_path(@hauler), pickup_path(pickups(:saturday)), pickup_packing_list_path(pickups(:saturday)),
     edit_pickup_spot_path(pickup_spots(:usual_spot))].each do |path|
      get path

      assert_response :not_found, path
    end
    post hauler_pickup_spots_path(@hauler), params: { pickup_spot: { name: 'Mine' } }

    assert_response :not_found
  end

  private

  def hand_off_rows
    css_select('.hand-off').map do |row|
      [row.at_css('.customer-name').text.squish, row.at_css('.hand-off-total').text.squish]
    end
  end
end
