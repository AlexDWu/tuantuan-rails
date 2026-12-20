# frozen_string_literal: true

require 'test_helper'

# The Crew's Customer list, and removing a Customer (ADR 0006).
class CustomerMembershipsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
  end

  test 'Crew see each Customer’s name, phone number, joined date, and whether they’re new' do
    sign_in_as users(:lily)
    get hauler_customer_memberships_path(@hauler)

    assert_response :success
    assert_select 'li', text: /Bob\s+New.*\+14155550103.*Joined #{I18n.l(2.days.ago.to_date, format: :long)}/m
    assert_select 'li', text: /Alice.*\+14155550102/m
  end

  test 'Removed Customers are listed apart, with no Remove button' do
    sign_in_as users(:jenny)
    get hauler_customer_memberships_path(@hauler)

    assert_select '#removed-customers li', text: /Ray/
    assert_select '#customers li', text: /Ray/, count: 0
    assert_select '#removed-customers a', text: 'Remove', count: 0
  end

  test 'Customers and Visitors can’t see the Customer list' do
    sign_in_as users(:alice)
    get hauler_customer_memberships_path(@hauler)

    assert_response :not_found

    sign_out
    get hauler_customer_memberships_path(@hauler)

    assert_redirected_to new_session_path
  end

  test 'removing a Customer asks about each open Order' do
    sign_in_as users(:lily)
    get remove_hauler_customer_membership_path(@hauler, customer_memberships(:alice_jenny))

    assert_response :success
    assert_select 'fieldset', count: 2
    assert_select 'fieldset', text: /Farm produce.*\$12\.50/m
    assert_select 'fieldset', text: /Last week's market/
    assert_select "input[type=radio][name='orders[#{orders(:alice_produce).id}]'][value=cancel]"
    assert_select "input[type=radio][name='orders[#{orders(:alice_produce).id}]'][value=keep]"
  end

  test 'Crew remove a Customer, cancelling one open Order and keeping another' do
    sign_in_as users(:lily)

    delete hauler_customer_membership_path(@hauler, customer_memberships(:alice_jenny)),
           params: { orders: { orders(:alice_produce).id => 'cancel', orders(:alice_closed).id => 'keep' } }

    assert_redirected_to hauler_customer_memberships_path(@hauler)
    follow_redirect!

    assert_select '.notice', text: /Alice is no longer your Customer/
    assert_predicate customer_memberships(:alice_jenny).reload, :removed?
    assert_not Order.exists?(orders(:alice_produce).id), 'the cancelled Order is gone'
    assert Order.exists?(orders(:alice_closed).id), 'the kept Order stays'
  end

  test 'Crew remove a Customer and keep all their Orders' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Order.count } do
      delete hauler_customer_membership_path(@hauler, customer_memberships(:bob_jenny)),
             params: { orders: { orders(:bob_produce).id => 'keep' } }
    end

    assert_predicate customer_memberships(:bob_jenny).reload, :removed?
  end

  test 'removal is refused until every open Order has a choice' do
    sign_in_as users(:lily)

    assert_no_difference -> { Order.count } do
      delete hauler_customer_membership_path(@hauler, customer_memberships(:alice_jenny)),
             params: { orders: { orders(:alice_produce).id => 'cancel' } }
    end

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Choose whether to cancel or keep each Order/
    assert_predicate customer_memberships(:alice_jenny).reload, :active?
  end

  test 'a Customer with no Orders is removed without questions' do
    newcomer = User.create!(phone: '+14155550177', name: 'Mei')
    membership = CustomerMembership.join(hauler: @hauler, user: newcomer)
    sign_in_as users(:lily)
    get remove_hauler_customer_membership_path(@hauler, membership)

    assert_select 'fieldset', count: 0
    delete hauler_customer_membership_path(@hauler, membership)

    assert_predicate membership.reload, :removed?
  end

  test 'a removed Customer can’t order or rejoin through the Join Link' do
    sign_in_as users(:lily)
    delete hauler_customer_membership_path(@hauler, customer_memberships(:bob_jenny)),
           params: { orders: { orders(:bob_produce).id => 'keep' } }

    sign_in_as users(:bob)
    get join_link_path(@hauler)

    assert_response :forbidden
    assert_predicate customer_memberships(:bob_jenny).reload, :removed?

    assert_no_difference -> { Order.count } do
      post orders_path, params: { order: { haul_id: hauls(:midweek).id } }
    end
  end

  test 'Customers can’t remove anyone' do
    sign_in_as users(:alice)

    delete hauler_customer_membership_path(@hauler, customer_memberships(:bob_jenny)),
           params: { orders: { orders(:bob_produce).id => 'keep' } }

    assert_response :not_found
    assert_predicate customer_memberships(:bob_jenny).reload, :active?
  end

  test 'a Customer of another Hauler can’t be removed from here' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Apples', link_name: 'alices-apples')
    other.save!
    membership = CustomerMembership.join(hauler: other, user: users(:bob))
    sign_in_as users(:lily)

    delete hauler_customer_membership_path(@hauler, membership)

    assert_response :not_found
    assert_predicate membership.reload, :active?
  end
end
