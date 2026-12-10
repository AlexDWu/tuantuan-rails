# frozen_string_literal: true

require 'application_system_test_case'

class OrderFlowTest < ApplicationSystemTestCase
  test 'Hauler opens a haul, Customer orders through the shared link, Hauler sees the order' do
    haul = hauls(:upcoming)
    haul.items.create!(name: 'Persimmons', max_quantity: 4)

    sign_in users(:jenny)
    visit haul_path(haul)
    click_on 'Open for orders'

    assert_text 'Haul is open for orders'
    assert_text 'status: open'

    switch_to users(:bob)
    visit "/#{haul.sqid}"
    within('.card', text: 'Persimmons') { fill_in 'Quantity', with: 3 }
    within('.card', text: 'Honey') { fill_in 'Quantity', with: 1 }
    click_on 'Create Order'

    assert_text 'Order successfully created'

    switch_to users(:jenny)
    visit haul_orders_path(haul)

    within('tr', text: 'bob@example.com') do
      assert_selector 'td', text: '3'
      assert_selector 'td', text: '1'
    end
  end

  private

  def switch_to(user)
    sign_out :user
    sign_in user
  end
end
