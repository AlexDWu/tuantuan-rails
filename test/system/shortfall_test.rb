# frozen_string_literal: true

require 'application_system_test_case'

# Journey 3: Jenny resolves a Shortfall and views the shopping list.
class ShortfallTest < ApplicationSystemTestCase
  test 'Jenny gets less bok choy than ordered, shares it out, and sees the shopping list' do
    haul = hauls(:produce)

    sign_in_as users(:jenny)
    visit haul_shopping_list_path(haul)

    within('li.product', text: 'Bok choy') { assert_text '6' }
    click_on 'Bok choy'

    assert_selector 'h1', text: 'Short on Bok choy'
    fill_in 'How much Bok choy did you get?', with: '3'
    click_on 'Share it out'

    # Alice ordered first, so the suggestion fills her Order before Bob's.
    assert_field 'Alice gets', with: '2'
    assert_field 'Bob gets', with: '1'
    within('.allocation', text: 'Bob') { assert_text 'New' }
    assert_selector '[data-shortfall-target=count]', text: '3'

    # Jenny gives Bob, who is new, a little more; the count goes over and back.
    fill_in 'Bob gets', with: '2'

    assert_selector '[data-shortfall-target=count]', text: '4'
    assert_text 'more than you got'

    fill_in 'Alice gets', with: '1'

    assert_selector '[data-shortfall-target=count]', text: '3'
    assert_no_text 'more than you got'
    click_on 'Save amounts'

    assert_text 'Bok choy shared out'
    assert_selector 'h1', text: 'Shopping list'
    within('li.product', text: 'Bok choy') { assert_text '3' }
  end

  test 'Jenny cancels lychees from every Order' do
    haul = hauls(:produce)

    sign_in_as users(:jenny)
    visit haul_shopping_list_path(haul)
    click_on 'Lychees'
    fill_in 'How much Lychees did you get?', with: '0'
    click_on 'Share it out'
    click_on 'Cancel Lychees from every Order'

    assert_text 'Lychees cancelled from every Order'
    within('li.product', text: 'Lychees') { assert_text '0' }
  end
end
