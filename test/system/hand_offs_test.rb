# frozen_string_literal: true

require 'application_system_test_case'

# Journey 4: Saturday-night Hand-offs and Payments.
class HandOffsSystemTest < ApplicationSystemTestCase
  test 'Lily hands out bags at the usual spot, marks who paid, and checks who still owes' do
    sign_in_as users(:lily)
    visit hauler_path(haulers(:jenny))
    click_on 'Pickups'
    click_on 'Usual spot'

    assert_text '2 Customers collecting'

    # Bob, who is New, pays cash for his $82.00 and takes his bags.
    within('.hand-off', text: 'Bob') do
      assert_text 'New'
      assert_text 'Owes $82.00'
      fill_in 'How Bob paid', with: 'Cash'
      click_on 'Mark paid $82.00'
    end

    assert_text 'Bob paid $82.00.'
    within('.hand-off', text: 'Bob') do
      assert_text 'Paid'
      assert_text 'Cash'
      click_on 'Handed over'
    end

    assert_text 'Bob handed over.'
    within('.hand-off', text: 'Bob') do
      assert_no_text 'New'
      assert_text 'Handed over'
    end

    # Alice takes her bags and will pay later.
    within('.hand-off', text: 'Alice') { click_on 'Handed over' }

    assert_text 'Alice handed over.'

    click_on 'Unpaid'

    assert_selector 'h1', text: 'Unpaid'
    within('#owing') do
      assert_selector '.hand-off', count: 1
      assert_text 'Alice'
      assert_text 'Owes $12.50'
    end

    # Alice sees what she owes on her Orders.
    sign_in_as users(:alice)
    visit orders_path

    within('.hand-off', text: 'Farm produce') do
      assert_text 'Owes $12.50'
      assert_text 'Collected'
    end
  end
end
