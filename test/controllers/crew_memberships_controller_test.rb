# frozen_string_literal: true

require 'test_helper'

class CrewMembershipsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
  end

  test 'the Owner adds someone who has signed in before to the Crew by phone number' do
    sign_in_as users(:jenny)

    post hauler_crew_memberships_path(@hauler), params: { phone: '(415) 555-0102' }

    assert_redirected_to hauler_crew_memberships_path(@hauler)
    follow_redirect!

    assert_select 'li', text: /Alice/
    assert_includes @hauler.crew, users(:alice)
  end

  test 'the Owner adds someone who has never signed in, and they can sign in as Crew' do
    sign_in_as users(:jenny)

    assert_difference -> { User.count } do
      post hauler_crew_memberships_path(@hauler), params: { phone: '415-555-0177' }
    end
    follow_redirect!

    assert_select 'li', text: /Not signed in yet.*\+14155550177/m
    newcomer = User.find_by!(phone: '+14155550177')

    assert_equal newcomer, User.for_phone!('+14155550177'), 'signing in finds the person the Owner added'
    newcomer.update!(name: 'Grace')
    sign_in_as newcomer
    get hauler_path(@hauler)

    assert_response :success
  end

  test 'adding something that is not a phone number is refused' do
    sign_in_as users(:jenny)

    assert_no_difference -> { CrewMembership.count } do
      post hauler_crew_memberships_path(@hauler), params: { phone: 'my daughter' }
    end

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: 'That doesn’t look like a phone number'
  end

  test 'adding someone already on the Crew is refused' do
    sign_in_as users(:jenny)

    assert_no_difference -> { CrewMembership.count } do
      post hauler_crew_memberships_path(@hauler), params: { phone: '+14155550120' }
    end

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: 'User is already on the Crew'
  end

  test 'the Owner removes a Crew member, who then loses access to the Hauler' do
    sign_in_as users(:jenny)

    delete hauler_crew_membership_path(@hauler, crew_memberships(:lily_crew))

    assert_redirected_to hauler_crew_memberships_path(@hauler)
    assert_not_includes @hauler.reload.crew, users(:lily)

    sign_in_as users(:lily)
    get hauler_path(@hauler)

    assert_response :not_found
    get edit_haul_path(hauls(:produce))

    assert_response :not_found
    get hauler_crew_memberships_path(@hauler)

    assert_response :not_found
  end

  test 'the Owner cannot be removed' do
    sign_in_as users(:jenny)

    delete hauler_crew_membership_path(@hauler, crew_memberships(:jenny_owner))

    assert_response :not_found
    assert_includes @hauler.reload.crew, users(:jenny)
  end

  test 'Crew see the Crew but cannot add or remove anyone' do
    sign_in_as users(:lily)
    get hauler_crew_memberships_path(@hauler)

    assert_response :success
    assert_select 'li:first-child', text: /Jenny.*Owner/m
    assert_select 'form[action=?]', hauler_crew_memberships_path(@hauler), count: 0
    assert_select 'button', text: 'Remove', count: 0

    assert_no_difference -> { CrewMembership.count } do
      post hauler_crew_memberships_path(@hauler), params: { phone: '+14155550102' }
    end
    assert_response :not_found

    assert_no_difference -> { CrewMembership.count } do
      delete hauler_crew_membership_path(@hauler, crew_memberships(:lily_crew))
    end
    assert_response :not_found
  end

  test 'someone not on the Crew cannot see it' do
    sign_in_as users(:alice)
    get hauler_crew_memberships_path(@hauler)

    assert_response :not_found
  end
end
