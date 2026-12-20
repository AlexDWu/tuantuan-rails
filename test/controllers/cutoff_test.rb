# frozen_string_literal: true

require 'test_helper'

# Customers change their own Order until the Cutoff. After it only the Crew
# can, and the Crew can move the Cutoff, even after it passed (ADR 0003).
class CutoffTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
    @order = orders(:alice_produce)
    @line = order_lines(:alice_bok_choy)
  end

  test 'a Customer changes their Order right up to the Cutoff' do
    travel_to @haul.cutoff - 1.minute do
      sign_in_as users(:alice)
      change_bok_choy_to 3

      assert_redirected_to edit_order_path(@order)
      assert_equal 3, @line.reload.quantity
    end
  end

  test 'a Customer is blocked after the Cutoff and the Crew is not' do
    travel_to @haul.cutoff + 1.minute do
      sign_in_as users(:alice)
      change_bok_choy_to 3

      assert_response :unprocessable_content
      assert_equal 2, @line.reload.quantity

      sign_in_as users(:lily)
      patch haul_crew_order_path(@haul, @order), params: { order: { order_lines_attributes: {
        '0' => { id: @line.id, quantity: 3 }
      } } }

      assert_equal 3, @line.reload.quantity
    end
  end

  test 'a Customer can’t order on the shared link after the Cutoff' do
    travel_to @haul.cutoff + 1.minute do
      sign_in_as users(:jenny)

      assert_no_difference -> { Order.count } do
        post orders_path, params: { order: { haul_id: @haul.id, order_lines_attributes: {
          '0' => { size_id: sizes(:bok_choy_bunch).id, quantity: 1 }
        } } }
      end
      assert_response :unprocessable_content
    end
  end

  test 'the Crew moving a passed Cutoff later reopens ordering' do
    travel_to @haul.cutoff + 1.hour do
      sign_in_as users(:lily)
      patch haul_path(@haul), params: { haul: { cutoff: 1.day.from_now } }

      assert_redirected_to haul_path(@haul)

      sign_in_as users(:alice)
      get edit_order_path(@order)

      assert_select 'form[action=?]', order_path(@order)
      change_bok_choy_to 3

      assert_redirected_to edit_order_path(@order)
      assert_equal 3, @line.reload.quantity
    end
  end

  test 'a Customer sees the Cutoff on the order form and their Order' do
    travel_to Time.zone.local(2026, 12, 17, 9) do
      @haul.update!(cutoff: Time.zone.local(2026, 12, 19, 18))
      sign_in_as users(:alice)

      get haul_link_path(@haul)

      assert_select '[data-cutoff]', text: /Cutoff\s+Sat, Dec 19, 6:00 PM/

      get edit_order_path(@order)

      assert_select '[data-cutoff]', text: /Cutoff\s+Sat, Dec 19, 6:00 PM/
    end
  end

  test 'after the Cutoff a Customer sees their Order read-only and that ordering has closed' do
    travel_to @haul.cutoff + 1.minute do
      sign_in_as users(:alice)
      get edit_order_path(@order)

      assert_select 'form[action=?]', order_path(@order), 0
      assert_select '[data-cutoff]', text: /Ordering closed/
      assert_select 'li', text: /Bok choy.*Bunch.*2 × \$3\.00/m
      assert_select 'p', text: /Total\s+\$12\.50/
    end
  end

  private

  def change_bok_choy_to(quantity)
    patch order_path(@order), params: { order: { order_lines_attributes: { '0' => { id: @line.id, quantity: } } } }
  end
end
