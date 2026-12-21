# frozen_string_literal: true

require 'test_helper'

# The Crew changing a Customer's Order, often after the Cutoff, to apply a
# special request agreed in WeChat (ADR 0003). Lily is Jenny's Crew.
class CrewOrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
    @order = orders(:alice_produce)
  end

  test 'Crew change an Order after the Cutoff, in part Sizes' do
    travel_to @haul.cutoff + 1.hour do
      sign_in_as users(:lily)
      update_order order_lines_attributes: { '0' => { id: order_lines(:alice_bok_choy).id, quantity: '2.5' } }

      assert_redirected_to edit_haul_crew_order_path(@haul, @order)
      assert_equal 2.5, order_lines(:alice_bok_choy).reload.quantity
    end
  end

  test 'the notice names a Customer who hasn’t given a name by their phone' do
    users(:alice).update!(name: nil)
    sign_in_as users(:lily)
    update_order note: 'Big bunches'
    follow_redirect!

    assert_select '.notice', text: '+14155550102’s order updated'
  end

  test 'Crew set a custom unit price on a line' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { id: order_lines(:alice_eggs).id, quantity: 1, unit_price: '5' } }

    assert_equal 500, order_lines(:alice_eggs).reload.unit_price_cents
    follow_redirect!

    assert_select '[data-order-total]', text: '$11.00' # 2 × $3 + $5
  end

  test 'Crew add a line for a Size at its price, or at a price they choose' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: {
      '0' => { size_id: sizes(:lychees_full_box).id, quantity: 1 },
      '1' => { size_id: sizes(:lychees_half_box).id, quantity: 1, unit_price: '20' }
    }

    lines = @order.order_lines.where(product: products(:lychees))
                  .to_h { |line| [line.size.name, line.unit_price_cents] }

    assert_equal({ 'Full box' => 4500, 'Half box' => 2000 }, lines)
  end

  test 'Crew add a custom line with no Size, at an amount and price they choose' do
    travel_to @haul.cutoff + 1.hour do
      sign_in_as users(:lily)
      update_order order_lines_attributes: { '0' => {
        product_id: products(:lychees).id, quantity: '0.25', unit_price: '48', note: 'quarter box'
      } }

      line = @order.order_lines.find_by!(product: products(:lychees))

      assert_nil line.size
      assert_equal [0.25, 4800, 'quarter box'], [line.quantity, line.unit_price_cents, line.note]
      assert_equal 2450, @order.reload.total_cents # $12.50 + 0.25 × $48
    end
  end

  test 'the edit page offers every Size, the custom lines and a new custom line' do
    order = orders(:bob_produce)
    order.order_lines.create!(product: products(:eggs), quantity: 0.5, unit_price_cents: 300, note: 'half dozen')
    sign_in_as users(:lily)
    get edit_haul_crew_order_path(@haul, order)

    assert_response :success
    assert_select 'h1', text: /Bob/
    assert_select '.card', text: /Lychees/ do
      assert_select 'label', text: /Half box/
      assert_select 'input[name*=quantity][step=any]'
    end
    assert_select '.card', text: /Eggs/ do
      assert_select 'input[name*="[note]"][value=?]', 'half dozen'
    end
    assert_select 'select[name*=product_id]' do
      assert_select 'option', text: 'Lychees'
    end
    assert_select '[data-order-total]', text: '$83.50' # $82 + 0.5 × $3
  end

  test 'Crew add a note to an Order that the Customer doesn’t see' do
    sign_in_as users(:lily)
    update_order note: 'Alex is picking up for this one'

    assert_equal 'Alex is picking up for this one', @order.reload.note
    follow_redirect!

    assert_select 'textarea', text: /Alex is picking up/

    sign_in_as users(:alice)
    get edit_order_path(@order)

    assert_no_match(/Alex is picking up/, response.body)
  end

  test 'Crew setting a line to zero removes it' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { id: order_lines(:alice_eggs).id, quantity: '0' } }

    assert_not OrderLine.exists?(order_lines(:alice_eggs).id)
  end

  test 'Crew can go over a Product’s limit to honour a special request' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { size_id: sizes(:lychees_full_box).id, quantity: 3 } }

    assert_redirected_to edit_haul_crew_order_path(@haul, @order) # 1.5 + 3 = 4.5 of 4
  end

  test 'a bad price is refused' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { id: order_lines(:alice_eggs).id, unit_price: 'lots' } }

    assert_response :unprocessable_content
    assert_equal 650, order_lines(:alice_eggs).reload.unit_price_cents
  end

  test 'a line can’t be for another Haul’s Product' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { product_id: products(:melon).id, quantity: 1, unit_price: '8' } }

    assert_response :unprocessable_content
  end

  test 'a Customer can’t use the Crew’s order page' do
    sign_in_as users(:alice)
    get edit_haul_crew_order_path(@haul, @order)

    assert_response :not_found

    update_order order_lines_attributes: { '0' => { id: order_lines(:alice_eggs).id, unit_price: '0' } }

    assert_response :not_found
    assert_equal 650, order_lines(:alice_eggs).reload.unit_price_cents
  end

  test 'an Order from another Haul is not found through this Haul' do
    sign_in_as users(:lily)
    get edit_haul_crew_order_path(@haul, orders(:alice_closed))

    assert_response :not_found
  end

  # Changed by Crew

  test 'an Order the Crew changed is marked, and the Customer sees it' do
    travel_to @haul.cutoff + 1.hour do
      sign_in_as users(:lily)
      update_order order_lines_attributes: { '0' => { id: order_lines(:alice_bok_choy).id, quantity: 3 } }

      assert_equal Time.current, @order.reload.changed_by_crew_at

      sign_in_as users(:alice)
      get edit_order_path(@order)

      assert_select '[data-changed-by-crew]', text: /Changed by Crew/
      assert_select 'li', text: /Bok choy.*3 × \$3\.00/m
      get orders_path

      assert_select 'li', text: /Farm produce.*Changed by Crew.*\$15\.50/m
    end
  end

  test 'before the Cutoff a Customer sees a part Size the Crew set but can’t edit it' do
    sign_in_as users(:lily)
    update_order order_lines_attributes: { '0' => { id: order_lines(:alice_bok_choy).id, quantity: '2.5' } }

    sign_in_as users(:alice)
    get edit_order_path(@order)

    assert_select '.card', text: /Bok choy/ do
      assert_select 'input[name*=quantity]', 0
      assert_select 'span', text: /2\.5 × \$3\.00/
    end
    assert_select '[data-order-total-target=total]', text: '$14.00'
  end

  test 'an Order the Crew saved without changing is not marked' do
    sign_in_as users(:lily)
    update_order note: '', order_lines_attributes: {
      '0' => { id: order_lines(:alice_bok_choy).id, quantity: '2', unit_price: '3.00' },
      '1' => { size_id: sizes(:lychees_full_box).id, quantity: '0' }
    }

    assert_nil @order.reload.changed_by_crew_at

    sign_in_as users(:alice)
    get edit_order_path(@order)

    assert_select '[data-changed-by-crew]', 0
  end

  test 'the Crew see which Orders they changed, with a link to change each' do
    @order.update!(changed_by_crew_at: Time.current, note: 'Alex is picking up')
    sign_in_as users(:lily)
    get haul_orders_path(@haul)

    assert_select 'tr', text: /Alice/ do
      assert_select 'a[href=?]', edit_haul_crew_order_path(@haul, @order)
      assert_select 'td', text: /Changed/
      assert_select 'td', text: /Alex is picking up/
    end
  end

  test 'the orders table shows custom lines' do
    @order.order_lines.create!(product: products(:lychees), quantity: 0.25, unit_price_cents: 4800, note: 'quarter box')
    sign_in_as users(:lily)
    get haul_orders_path(@haul)

    assert_select 'tr', text: /Alice/ do
      assert_select 'td', text: /0\.25 Lychees × \$48\.00 \(quarter box\)/
      assert_select 'td', text: '$24.50'
    end
  end

  private

  def update_order(attributes)
    patch haul_crew_order_path(@haul, @order), params: { order: attributes }
  end
end
