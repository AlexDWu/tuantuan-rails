# frozen_string_literal: true

require 'test_helper'

# The Join Link (ADR 0006): whoever opens it and signs in is a Customer
# straight away, the Crew can reset it, and a Removed Customer can't use it to
# come back.
class JoiningTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
  end

  test 'a signed-out person opens the Join Link, signs in with a code, and is a Customer' do
    get join_link_path(@hauler)

    assert_redirected_to new_session_path

    post sign_in_code_path, params: { phone: '415 555 0177' }
    post session_path, params: { code: Rails.configuration.x.sign_in_codes.fixed_code }

    assert_redirected_to edit_profile_path
    patch profile_path, params: { user: { name: 'Mei' } }

    assert_redirected_to join_link_url(@hauler)
    assert_difference -> { @hauler.customer_memberships.active.count } do
      get join_link_path(@hauler)
    end
    assert_redirected_to hauler_link_path(@hauler)
    follow_redirect!

    assert_select '.notice', text: /You’re a Customer of Jenny’s Gilroy Haul/
    membership = @hauler.customer_memberships.find_by!(user: User.find_by!(phone: '+14155550177'))

    assert_predicate membership, :active?
    assert_in_delta Time.current, membership.joined_at, 1.minute
  end

  test 'a new Customer can order straight away' do
    newcomer = User.create!(phone: '+14155550177', name: 'Mei')
    sign_in_as newcomer
    get join_link_path(@hauler)

    assert_difference -> { newcomer.orders.count } do
      post orders_path, params: order_params(hauls(:produce), sizes(:bok_choy_bunch) => 2)
    end
  end

  test 'opening the Join Link again as a Customer changes nothing' do
    sign_in_as users(:alice)

    assert_no_difference -> { CustomerMembership.count } do
      get join_link_path(@hauler)
    end
    assert_redirected_to hauler_link_path(@hauler)
    assert_in_delta 6.months.ago, customer_memberships(:alice_jenny).reload.joined_at, 1.day
  end

  test 'a Crew member who opens the Join Link becomes a Customer too' do
    sign_in_as users(:lily)

    assert_difference -> { @hauler.customer_memberships.active.where(user: users(:lily)).count } do
      get join_link_path(@hauler)
    end
  end

  test 'a Removed Customer opening the Join Link is told they can’t order, and stays removed' do
    sign_in_as users(:ray)
    get join_link_path(@hauler)

    assert_response :forbidden
    assert_select 'p', text: /can’t order from Jenny’s Gilroy Haul/
    assert_predicate customer_memberships(:ray_jenny).reload, :removed?
  end

  test 'a wrong token is not a Join Link' do
    sign_in_as users(:ray)

    assert_no_difference -> { CustomerMembership.count } do
      get "/jenny/join/#{'x' * 24}"
    end
    assert_response :not_found
    assert_select 'p', text: /no longer works/
  end

  test 'the Crew sees the Join Link on the Hauler’s page' do
    sign_in_as users(:lily)
    get hauler_path(@hauler)

    assert_select 'input[readonly][value=?]', join_link_url(@hauler)
  end

  test 'the Crew resets the Join Link: the old one stops working, Customers stay' do
    old_link = join_link_path(@hauler)
    sign_in_as users(:lily)
    patch hauler_join_link_path(@hauler)

    assert_redirected_to hauler_path(@hauler)
    assert_not_equal old_link, join_link_path(@hauler.reload)

    sign_in_as User.create!(phone: '+14155550177', name: 'Mei')

    assert_no_difference -> { CustomerMembership.count } do
      get old_link
    end
    assert_response :not_found
    assert_difference -> { CustomerMembership.count } do
      get join_link_path(@hauler)
    end
    assert_predicate customer_memberships(:alice_jenny).reload, :active?
  end

  test 'only the Crew can reset the Join Link' do
    sign_in_as users(:alice)

    assert_no_changes -> { @hauler.reload.join_token } do
      patch hauler_join_link_path(@hauler)
    end
    assert_response :not_found
  end

  test 'a renamed Hauler’s old link name still works in the Join Link' do
    old_link = join_link_path(@hauler)
    @hauler.update!(link_name: 'jenny-gilroy')
    sign_in_as User.create!(phone: '+14155550177', name: 'Mei')
    get old_link

    assert_redirected_to join_link_path(@hauler)
  end

  private

  def order_params(haul, quantities)
    lines = quantities.map { |size, quantity| { size_id: size.id, quantity: } }
    { order: { haul_id: haul.id, order_lines_attributes: lines } }
  end
end
