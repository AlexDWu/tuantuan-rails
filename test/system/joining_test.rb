# frozen_string_literal: true

require 'application_system_test_case'

# Journey 2: a new Customer joins through the Join Link with an SMS code and orders.
class JoiningTest < ApplicationSystemTestCase
  test 'a new Customer taps the Join Link, signs in with a texted code, and orders' do
    hauler = haulers(:jenny)

    visit join_link_path(hauler)
    fill_in 'Phone number', with: '415 555 0177'
    click_on 'Text me a code'
    fill_in 'Code', with: Rails.configuration.x.sign_in_codes.fixed_code
    click_on 'Sign in'
    fill_in 'Name', with: 'Mei'
    click_on 'Save'

    assert_text 'You’re a Customer of Jenny’s Gilroy Haul'
    assert_no_text 'need to be a Customer'

    click_on 'Farm produce'
    within('.card', text: 'Lychees') { fill_in 'Half box', with: 1 }
    within('.card', text: 'Bok choy') { fill_in 'Bunch', with: 2 }

    assert_selector '[data-order-total-target=total]', text: '$31.00'

    click_on 'Create Order'

    assert_text 'Order successfully created'
    assert_selector '[data-order-total-target=total]', text: '$31.00'
    assert_equal 3100, User.find_by!(phone: '+14155550177').orders.sole.total_cents
  end

  test 'a Visitor sees they need to be a Customer to order' do
    visit '/jenny/farm-produce'

    assert_text 'Only Customers of Jenny’s Gilroy Haul can see what’s on offer'
    assert_no_button 'Create Order'
  end
end
