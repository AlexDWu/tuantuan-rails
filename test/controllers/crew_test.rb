# frozen_string_literal: true

require 'test_helper'

# What a Crew member (Jenny's daughter Lily) can and can't do compared with
# the Owner (ADR 0005).
class CrewTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
    sign_in_as users(:lily)
  end

  test 'Crew see the Hauler in My Haulers and open its page' do
    get root_path

    assert_select 'a', text: @hauler.name
    get hauler_path(@hauler)

    assert_response :success
    assert_select 'a', text: 'Farm produce'
  end

  test 'Crew create, edit and open a Haul' do
    post hauler_hauls_path(@hauler), params: { haul: { name: 'Lily’s market run', cutoff: 2.days.from_now } }
    haul = Haul.last

    assert_redirected_to haul_path(haul)
    patch haul_path(haul), params: { haul: { name: 'Sunday market run' } }

    assert_equal 'Sunday market run', haul.reload.name
    patch open_haul_path(haul)

    assert_predicate haul.reload, :open?
  end

  test 'Crew see a Haul’s Orders' do
    get haul_orders_path(hauls(:produce))

    assert_response :success
    assert_select 'tr', text: /Alice/
  end

  test 'Crew cannot delete the Hauler, the Owner can' do
    assert_no_difference -> { Hauler.count } do
      delete hauler_path(@hauler)
    end
    assert_response :not_found

    sign_in_as users(:jenny)

    assert_difference -> { Hauler.count }, -1 do
      delete hauler_path(@hauler)
    end
    assert_redirected_to haulers_path
  end

  test 'a Crew member can also order from the same Hauler as a Customer' do
    assert_difference -> { users(:lily).orders.count } do
      post orders_path, params: { order: { haul_id: hauls(:midweek).id,
                                           hand_off_method: "pickup-#{pickups(:saturday).id}" } }
    end
    assert_redirected_to edit_order_path(Order.last)
  end

  test 'the Hauler page links to the Crew, and only the Owner sees Delete Hauler' do
    get hauler_path(@hauler)

    assert_select 'a[href=?]', hauler_crew_memberships_path(@hauler), text: 'Crew'
    assert_select 'button', text: 'Delete Hauler', count: 0

    sign_in_as users(:jenny)
    get hauler_path(@hauler)

    assert_select 'button', text: 'Delete Hauler'
  end
end
