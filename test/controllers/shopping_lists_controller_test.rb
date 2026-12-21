# frozen_string_literal: true

require 'test_helper'

class ShoppingListsControllerTest < ActionDispatch::IntegrationTest
  test 'totals each Product across all Orders in Product units, Sizes and custom lines included' do
    # The Crew added half a box of lychees to Alice's Order, with no Size.
    OrderLine.create!(order: orders(:alice_produce), product: products(:lychees), quantity: 0.5,
                      unit_price_cents: 2000)
    sign_in_as users(:jenny)

    get haul_shopping_list_path(hauls(:produce))

    assert_response :ok
    # Bob: 1 full box + 1 half box; Alice: 0.5 custom.
    assert_equal ['Bok choy 6', 'Eggs 1', 'Lychees 2'], shopping_list_rows
  end

  test 'lists Products nobody has ordered as zero' do
    sign_in_as users(:jenny)

    get haul_shopping_list_path(hauls(:upcoming))

    assert_equal ['Honey 0'], shopping_list_rows
  end

  test 'only the Crew can see the shopping list' do
    sign_in_as users(:alice)

    get haul_shopping_list_path(hauls(:produce))

    assert_response :not_found
  end

  private

  def shopping_list_rows
    css_select('li.product').map { |li| li.text.squish }
  end
end
