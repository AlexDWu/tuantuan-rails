# frozen_string_literal: true

require 'application_system_test_case'

class CrewOrderEditTest < ApplicationSystemTestCase
  test 'Crew change an Order after the Cutoff and the Customer sees the change' do
    haul = hauls(:closed)
    order = orders(:alice_closed)

    sign_in_as users(:lily)
    visit haul_orders_path(haul)
    click_on 'Alice'

    assert_selector 'h1', text: 'Alice’s order'
    within('.card', text: 'Melon') do
      fill_in 'Whole amount', with: '1.5'
      fill_in 'Whole price ($)', with: '6'
    end

    assert_selector '[data-order-total]', text: '$9.00'

    within('fieldset', text: 'Add a custom line') do
      select 'Melon', from: 'Product'
      fill_in 'Custom amount', with: '0.5'
      fill_in 'Custom price ($)', with: '4'
      fill_in 'Line note', with: 'bruised half'
    end

    assert_selector '[data-order-total]', text: '$11.00'

    fill_in 'Note for the Crew', with: 'Alex is picking up'
    click_on 'Save order'

    assert_text 'Alice’s order updated'
    assert_selector '[data-order-total]', text: '$11.00'

    sign_in_as users(:alice)
    visit edit_order_path(order)

    assert_text 'Ordering closed'
    assert_text 'Changed by Crew'
    assert_text '1.5 × $6.00'
    assert_text '0.5 × $4.00'
    assert_text 'Total $11.00'
    assert_no_text 'Alex is picking up'
  end

  test 'Crew move a passed Cutoff later from the Haul’s edit page' do
    haul = hauls(:closed)
    sign_in_as users(:lily)
    visit edit_haul_path(haul)
    fill_in 'Cutoff', with: 2.days.from_now
    click_on 'Update Haul'

    assert_selector 'h1', text: haul.name
    assert_no_text 'Ordering closed'
    assert_predicate haul.reload, :accepting_orders?
  end
end
