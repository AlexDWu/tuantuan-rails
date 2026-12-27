# frozen_string_literal: true

require 'test_helper'

# Resolving a Shortfall (ADR 0003): the Crew enter how much of a Product they
# got and decide how much each Order gets, from a suggestion of oldest first.
class ShortfallsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:jenny) }

  test 'asks how much was received' do
    get haul_product_shortfall_path(hauls(:produce), products(:bok_choy))

    assert_response :ok
    assert_select 'input[name=received]'
    assert_select 'p', text: /6 ordered/
  end

  test 'lists every Order with the Product and suggests oldest Order first' do
    get haul_product_shortfall_path(hauls(:produce), products(:bok_choy), received: 3)

    assert_response :ok
    # Alice ordered 2 bunches first and Bob 4 after: Alice gets all of hers.
    assert_equal [['Alice', 'Bunch × 2', '2'], ['Bob', 'Bunch × 4', '1']], allocation_rows
    assert_select '.allocation', text: /Bob.*New/m
    assert_select '[data-shortfall-target=count]', text: '3'
  end

  test 'saving sets each Order line to the amount the Crew chose' do
    patch haul_product_shortfall_path(hauls(:produce), products(:bok_choy)),
          params: { received: 3, units: { order_lines(:alice_bok_choy).id => '1',
                                          order_lines(:bob_bok_choy).id => '2' } }

    assert_redirected_to haul_shopping_list_path(hauls(:produce))
    follow_redirect!

    assert_select 'li.product', text: /Bok choy\s+3/
    assert_equal 1, order_lines(:alice_bok_choy).reload.quantity
    assert_equal 2, order_lines(:bob_bok_choy).reload.quantity
    assert orders(:bob_produce).reload.changed_by_crew_at
  end

  test 'a cleared amount takes the Product off that Order' do
    patch haul_product_shortfall_path(hauls(:produce), products(:bok_choy)),
          params: { received: 3, units: { order_lines(:alice_bok_choy).id => '',
                                          order_lines(:bob_bok_choy).id => '3' } }

    assert_redirected_to haul_shopping_list_path(hauls(:produce))
    assert_not OrderLine.exists?(order_lines(:alice_bok_choy).id)
    assert_equal 3, order_lines(:bob_bok_choy).reload.quantity
  end

  test 'amounts are in Product units, so a half box line gets twice as many half boxes' do
    full = order_lines(:bob_lychees_full)
    half = order_lines(:bob_lychees_half)

    patch haul_product_shortfall_path(hauls(:produce), products(:lychees)),
          params: { received: 1, units: { full.id => '0.5', half.id => '0.5' } }

    assert_equal 0.5, full.reload.quantity
    assert_equal 1, half.reload.quantity
  end

  test 'refuses to hand out more than was received' do
    patch haul_product_shortfall_path(hauls(:produce), products(:bok_choy)),
          params: { received: 3, units: { order_lines(:alice_bok_choy).id => '2',
                                          order_lines(:bob_bok_choy).id => '2' } }

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /4 handed out but only 3 received/
    # The Crew's amounts are kept so they can fix them.
    assert_equal [['Alice', 'Bunch × 2', '2'], ['Bob', 'Bunch × 4', '2']], allocation_rows
    assert_equal 2, order_lines(:alice_bok_choy).reload.quantity
    assert_equal 4, order_lines(:bob_bok_choy).reload.quantity
  end

  test 'refuses an amount that is not a number' do
    patch haul_product_shortfall_path(hauls(:produce), products(:bok_choy)),
          params: { received: 3, units: { order_lines(:alice_bok_choy).id => 'two' } }

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Amounts must be 0 or more/
    assert_equal 2, order_lines(:alice_bok_choy).reload.quantity
  end

  test 'a received amount of 0 cancels the Product from every Order' do
    get haul_product_shortfall_path(hauls(:produce), products(:lychees), received: 0)

    assert_select '.allocation input[value]', count: 0
    assert_select 'input[type=submit][value=?]', 'Cancel Lychees from every Order'

    patch haul_product_shortfall_path(hauls(:produce), products(:lychees)), params: { received: 0 }

    assert_redirected_to haul_shopping_list_path(hauls(:produce))
    assert_empty products(:lychees).order_lines.reload
    assert_equal [products(:bok_choy)], orders(:bob_produce).order_lines.map(&:product), 'Bob keeps his Bok choy'
    follow_redirect!

    assert_select 'li.product', text: /Lychees\s+0/
  end

  test 'refuses a negative amount received' do
    get haul_product_shortfall_path(hauls(:produce), products(:bok_choy), received: -1)

    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Received must be greater than or equal to 0/
  end

  test 'only the Crew can resolve a Shortfall' do
    sign_in_as users(:alice)

    get haul_product_shortfall_path(hauls(:produce), products(:bok_choy), received: 0)

    assert_response :not_found

    patch haul_product_shortfall_path(hauls(:produce), products(:bok_choy)), params: { received: 0 }

    assert_response :not_found
    assert_equal 2, order_lines(:alice_bok_choy).reload.quantity
  end

  private

  # Customer, what they ordered, and the amount filled in.
  def allocation_rows
    css_select('.allocation').map do |row|
      [row.at_css('.customer').text.squish, row.at_css('.ordered').text.squish, row.at_css('input')['value']]
    end
  end
end
