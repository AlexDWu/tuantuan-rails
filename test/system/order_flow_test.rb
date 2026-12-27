# frozen_string_literal: true

require 'application_system_test_case'

class OrderFlowTest < ApplicationSystemTestCase
  test 'Hauler opens a haul, Customer orders through the shared link, Hauler sees the order' do
    haul = hauls(:upcoming)
    haul.products.create!(name: 'Persimmons', limit: 4, sizes_attributes: [
                            { name: 'Full box', price: '45', units: 1 }, { name: 'Half box', price: '25', units: 0.5 }
                          ])

    sign_in_as users(:jenny)
    visit haul_path(haul)
    click_on 'Open for orders'

    assert_text 'Haul is open for orders'
    assert_text 'status: open'

    sign_in_as users(:bob)
    visit haul_link_path(haul)
    within('.card', text: 'Persimmons') do
      fill_in 'Full box', with: 1
      fill_in 'Half box', with: 1
    end

    assert_selector '[data-order-total-target=total]', text: '$70.00'

    within('.card', text: 'Honey') { fill_in 'Jar', with: 1 }

    assert_selector '[data-order-total-target=total]', text: '$82.00'

    click_on 'Create Order'

    assert_text 'Order successfully created'
    assert_selector '[data-order-total-target=total]', text: '$82.00'

    sign_in_as users(:jenny)
    visit haul_orders_path(haul)

    within('tr', text: 'Bob') do
      assert_selector 'td', text: '1', count: 3
      assert_selector 'td', text: '$82.00'
    end
  end
end
