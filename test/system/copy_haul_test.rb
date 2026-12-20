# frozen_string_literal: true

require 'application_system_test_case'

# Journey 1 of the spec: Jenny copies last week's Haul, adjusts it and opens it.
class CopyHaulTest < ApplicationSystemTestCase
  setup do
    products(:melon).images.attach(io: file_fixture('persimmons.png').open, filename: 'melon.png')
  end

  test 'Jenny copies last week’s Haul, adjusts it and opens it' do
    sign_in_as users(:jenny)
    visit hauler_path(haulers(:jenny))
    click_on "Last week's market"
    click_on 'Copy this Haul'

    assert_field 'Start from', with: hauls(:closed).id.to_s
    fill_in 'Name', with: 'This week’s market'
    fill_in 'Close time', with: 6.days.from_now
    click_on 'Create Haul'

    assert_selector 'h1', text: 'This week’s market'
    assert_text 'status: draft'
    within('.card', text: 'Melon') do
      assert_text(/Whole \(uses 1\)\s+\$8\.00/)
      assert_selector 'img[alt=Melon]'
      click_on 'Edit Melon'
    end

    assert_selector 'h1', text: 'Edit Melon'
    fill_in 'product_sizes_attributes_0_price', with: '9'
    click_on 'Save Product'

    assert_text 'Melon saved'
    within('.card', text: 'Melon') do
      assert_text(/Whole \(uses 1\)\s+\$9\.00/)
      assert_selector 'img[alt=Melon]'
    end

    fill_in 'Search past Products', with: 'lych'
    click_on 'Search'

    assert_selector 'h1', text: 'Add from history'
    click_on 'Add Lychees'

    assert_text 'Lychees added'
    within('.card', text: 'Lychees') { assert_text(/Half box \(uses 0\.5\)\s+\$25\.00/) }

    click_on 'Open for orders'

    assert_text 'Haul is open for orders'
    assert_text 'status: open'

    haul = Haul.find_by!(name: 'This week’s market')

    assert_equal hauls(:closed), haul.copied_from
    assert_equal 800, products(:melon).sizes.first.price_cents, 'last week’s price is untouched'
  end
end
