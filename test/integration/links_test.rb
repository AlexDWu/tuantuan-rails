# frozen_string_literal: true

require 'test_helper'

# Readable links (ADR 0002): /<hauler> and /<hauler>/<haul>, renames that keep
# old links working, and old /<sqid> short links.
class LinksTest < ActionDispatch::IntegrationTest
  test 'a Hauler page lists only its open Hauls, each linking to its Haul link' do
    sign_in_as users(:alice)
    get '/jenny'

    assert_response :success
    assert_select 'h1', 'Jenny’s Gilroy Haul'
    assert_select 'a[href=?]', '/jenny/farm-produce', text: 'Farm produce'
    assert_select 'a[href=?]', '/jenny/midweek-persimmons', text: 'Midweek persimmons'
    assert_select 'a', text: "Next week's market", count: 0
    assert_select 'a', text: "Last week's market", count: 0
  end

  test 'a Hauler page opens signed out (what it shows is in VisitorsTest)' do
    get '/jenny'

    assert_response :success
  end

  test 'an unknown link is not found' do
    sign_in_as users(:alice)
    get '/nobody'

    assert_response :not_found
    get '/jenny/nothing'

    assert_response :not_found
  end

  test 'a Haul link opens the order form, with a quantity for every Size' do
    sign_in_as users(:jenny)
    get '/jenny/farm-produce'

    assert_response :success
    assert_select 'h1', 'Farm produce'
    assert_select 'a[href=?]', '/jenny', text: 'Jenny’s Gilroy Haul'
    assert_select 'form[action=?]', orders_path
    assert_select 'input[name*=quantity]', 4
    assert_select '[data-order-total-target=total]', text: '$0.00'
  end

  test 'a Haul link for an existing Order adds lines for Products added after it was placed' do
    sign_in_as users(:bob)
    get '/jenny/farm-produce'

    assert_response :success
    assert_select 'form[action=?]', order_path(orders(:bob_produce))
    assert_select 'input[type=hidden][name*=size_id][value=?]', sizes(:eggs_dozen).id.to_s
  end

  test 'a draft Haul is only for the Crew' do
    sign_in_as users(:bob)
    get '/jenny/next-week'

    assert_response :not_found

    sign_in_as users(:jenny)
    get '/jenny/next-week'

    assert_response :success
    assert_select 'form', 0
    assert_select 'p', text: /not open for orders yet/
  end

  test 'a closed Haul says so, shows the person’s Order, and links to the Hauler’s open Hauls' do
    sign_in_as users(:alice)
    get '/jenny/last-week'

    assert_response :success
    assert_select 'form', 0
    assert_select 'p', text: /closed/
    assert_select 'h2', 'Your Order'
    assert_select 'li', text: /Melon, Whole × 1/
    assert_select 'li', text: /Total\s*\$8\.00/
    assert_select 'a[href=?]', '/jenny', text: /open Hauls/
  end

  test 'a closed Haul without an Order from the person shows no Order' do
    sign_in_as users(:bob)
    get '/jenny/last-week'

    assert_response :success
    assert_select 'p', text: /closed/
    assert_select 'h2', text: 'Your Order', count: 0
    assert_select 'p', text: /didn’t order/
  end

  test 'an old short link redirects to the Haul link' do
    sign_in_as users(:alice)
    get "/#{hauls(:produce).sqid}"

    assert_redirected_to '/jenny/farm-produce'
  end

  test 'a Hauler renamed keeps redirecting from its old link name, Haul links too' do
    haulers(:jenny).update!(link_name: 'jenny-gilroy')
    sign_in_as users(:alice)

    get '/jenny'

    assert_redirected_to '/jenny-gilroy'
    get '/jenny/farm-produce'

    assert_redirected_to '/jenny-gilroy/farm-produce'
  end

  test 'a Haul renamed keeps redirecting from its old link name' do
    hauls(:produce).update!(link_name: 'persimmons-dec-17')
    sign_in_as users(:alice)
    get '/jenny/farm-produce'

    assert_redirected_to '/jenny/persimmons-dec-17'
  end

  # Link names

  test 'a new Haul gets a link name from its name, numbered if the Hauler already has it' do
    sign_in_as users(:jenny)
    2.times do
      post hauler_hauls_path(haulers(:jenny)), params: { haul: { name: 'Farm produce', close_time: 2.days.from_now } }
    end

    assert_equal %w[farm-produce farm-produce-2 farm-produce-3],
                 haulers(:jenny).hauls.where('link_name LIKE ?', 'farm-produce%').order(:link_name).pluck(:link_name)
  end

  test 'Haul link names are unique within a Hauler, not across Haulers' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Haul.count } do
      post hauler_hauls_path(haulers(:jenny)),
           params: { haul: { name: 'Another', link_name: 'midweek-persimmons', close_time: 2.days.from_now } }
    end
    assert_response :unprocessable_content
    assert_select 'p', text: 'Link name has already been taken'

    bobs = Hauler.start(owner: users(:bob), name: 'Bob’s Berries', link_name: 'bob')
    bobs.save!
    sign_in_as users(:bob)

    assert_difference -> { bobs.hauls.count } do
      post hauler_hauls_path(bobs),
           params: { haul: { name: 'Midweek', link_name: 'midweek-persimmons', close_time: 2.days.from_now } }
    end
  end

  test 'a Haul cannot take a link name the app uses under a Hauler' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Haul.count } do
      post hauler_hauls_path(haulers(:jenny)),
           params: { haul: { name: 'Join us', link_name: 'join', close_time: 2.days.from_now } }
    end
    assert_select 'p', text: 'Link name is reserved'
  end

  test 'the Crew renames a Haul’s link name and the old link redirects' do
    sign_in_as users(:jenny)
    patch haul_path(hauls(:produce)), params: { haul: { link_name: 'persimmons-dec-17' } }
    get '/jenny/farm-produce'

    assert_redirected_to '/jenny/persimmons-dec-17'
  end

  test 'another Haul of the Hauler cannot take a former Haul link name' do
    hauls(:produce).update!(link_name: 'persimmons-dec-17')
    sign_in_as users(:jenny)
    patch haul_path(hauls(:midweek)), params: { haul: { link_name: 'farm-produce' } }

    assert_response :unprocessable_content
    assert_select 'p', text: 'Link name has already been taken'
  end

  test 'the Owner renames the Hauler’s link name and the old link redirects' do
    sign_in_as users(:jenny)
    get edit_hauler_path(haulers(:jenny))

    assert_response :success

    patch hauler_path(haulers(:jenny)), params: { hauler: { name: 'Jenny’s Haul', link_name: 'jenny-gilroy' } }

    assert_redirected_to hauler_path(haulers(:jenny))
    get '/jenny'

    assert_redirected_to '/jenny-gilroy'
  end

  test 'only the Owner can rename the Hauler' do
    haulers(:jenny).crew_memberships.create!(user: users(:alice), role: :crew)
    sign_in_as users(:alice)
    get edit_hauler_path(haulers(:jenny))

    assert_response :not_found

    patch hauler_path(haulers(:jenny)), params: { hauler: { link_name: 'alice' } }

    assert_response :not_found
    assert_equal 'jenny', haulers(:jenny).reload.link_name
  end

  test 'another Hauler cannot take a former Hauler link name' do
    haulers(:jenny).update!(link_name: 'jenny-gilroy')
    sign_in_as users(:alice)

    assert_no_difference -> { Hauler.count } do
      post haulers_path, params: { hauler: { name: 'Another Jenny', link_name: 'jenny' } }
    end
    assert_select 'p', text: 'Link name has already been taken'
  end

  test 'a Hauler renamed back to a former link name gets it back' do
    haulers(:jenny).update!(link_name: 'jenny-gilroy')
    haulers(:jenny).update!(link_name: 'jenny')
    sign_in_as users(:alice)

    get '/jenny'

    assert_response :success
    get '/jenny-gilroy'

    assert_redirected_to '/jenny'
  end
end
