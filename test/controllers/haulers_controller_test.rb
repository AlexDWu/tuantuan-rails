# frozen_string_literal: true

require 'test_helper'

class HaulersControllerTest < ActionDispatch::IntegrationTest
  test 'My Haulers lists only the Haulers the person is on the Crew of' do
    Hauler.start(owner: users(:bob), name: 'Bob’s Berries', link_name: 'bob').save!
    sign_in_as users(:jenny)
    get root_path

    assert_response :success
    assert_select 'a', text: 'Jenny’s Gilroy Haul'
    assert_select 'a', text: 'Bob’s Berries', count: 0
  end

  test 'a person creates a Hauler and becomes its Owner' do
    sign_in_as users(:alice)

    assert_difference -> { Hauler.count } do
      post haulers_path, params: { hauler: { name: 'Alice’s Orchard', link_name: 'alices-orchard' } }
    end
    hauler = Hauler.last

    assert_redirected_to hauler_path(hauler)
    assert_equal([[users(:alice), 'owner']], hauler.crew_memberships.map { |m| [m.user, m.role] })
  end

  test 'a link name another Hauler has is refused' do
    sign_in_as users(:alice)

    assert_no_difference -> { Hauler.count } do
      post haulers_path, params: { hauler: { name: 'Another Jenny', link_name: 'Jenny' } }
    end

    assert_response :unprocessable_content
    assert_select 'p', text: 'Link name has already been taken'
  end

  test 'a link name the app uses is refused' do
    sign_in_as users(:alice)

    assert_no_difference -> { Hauler.count } do
      post haulers_path, params: { hauler: { name: 'Sign in', link_name: 'session' } }
    end

    assert_response :unprocessable_content
    assert_select 'p', text: 'Link name is reserved'
  end

  test 'every top-level route is a reserved link name' do
    first_segments = Rails.application.routes.routes.filter_map do |route|
      route.path.spec.to_s[%r{\A/([a-z_]+)}, 1]
    end

    assert_empty first_segments.uniq - Hauler::RESERVED_LINK_NAMES
  end
end
