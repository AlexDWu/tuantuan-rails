# frozen_string_literal: true

require 'test_helper'

# What a Visitor (anyone, signed in or not, who isn't an active Customer or
# Crew) sees on a Hauler's pages, by the Hauler's Visitor setting, and that
# only Customers and Crew can order.
class VisitorsTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
    @visitor = User.create!(phone: '+14155550177', name: 'Mei')
  end

  # Hidden

  test 'with Visitors hidden, a signed-out Visitor sees no Hauls and is told to become a Customer' do
    get '/jenny'

    assert_response :success
    assert_select 'h1', 'Jenny’s Gilroy Haul'
    assert_select 'a', text: 'Farm produce', count: 0
    assert_select 'p', text: /Only Customers of Jenny’s Gilroy Haul can see what’s on offer/
    assert_select 'a[href=?]', new_session_path, text: /Sign in/
  end

  test 'with Visitors hidden, a Haul link shows no Products' do
    sign_in_as @visitor
    get '/jenny/farm-produce'

    assert_response :success
    assert_select 'h1', 'Farm produce'
    assert_select '.card', 0
    assert_select 'form', 0
    assert_select 'p', text: /Only Customers of Jenny’s Gilroy Haul/
  end

  test 'a signed-out Visitor who signs in from a Haul link comes back to it' do
    get '/jenny/farm-produce'
    post sign_in_code_path, params: { phone: users(:alice).phone }
    post session_path, params: { code: Rails.configuration.x.sign_in_codes.fixed_code }

    assert_redirected_to 'http://www.example.com/jenny/farm-produce'
  end

  # Products without prices

  test 'with Products without prices, a Visitor sees the Hauls and Products but no prices or order form' do
    @hauler.update!(visitor_view: :products)
    get '/jenny'

    assert_select 'a[href=?]', '/jenny/farm-produce', text: 'Farm produce'
    assert_select 'p', text: /You need to be a Customer of Jenny’s Gilroy Haul to order/

    get '/jenny/farm-produce'

    assert_response :success
    assert_select '.card h3', text: 'Lychees'
    assert_select '.card li', text: /Half box/
    assert_select 'body', text: /\$/, count: 0
    assert_select 'form', 0
    assert_select 'p', text: /You need to be a Customer of Jenny’s Gilroy Haul to order/
  end

  # Products with prices

  test 'with Products with prices, a Visitor sees prices but no order form' do
    @hauler.update!(visitor_view: :products_and_prices)
    sign_in_as @visitor
    get '/jenny/farm-produce'

    assert_select '.card li', text: /Half box\s*\$25\.00/
    assert_select 'form', 0
    assert_select 'p', text: /You need to be a Customer/
  end

  test 'a draft Haul stays hidden from Visitors whatever the setting' do
    @hauler.update!(visitor_view: :products_and_prices)
    get '/jenny/next-week'

    assert_response :not_found
  end

  # Customers and Crew

  test 'a Customer sees the order form whatever the Visitor setting' do
    sign_in_as users(:bob)
    get '/jenny'

    assert_select 'a', text: 'Farm produce'
    assert_select 'p', text: /need to be a Customer/, count: 0
    get '/jenny/farm-produce'

    assert_select 'form[action=?]', order_path(orders(:bob_produce))
  end

  test 'the Crew sees the order form, so they can order for their own household' do
    sign_in_as users(:lily)
    get '/jenny/farm-produce'

    assert_select 'form[action=?]', orders_path
  end

  test 'a Removed Customer sees what a Visitor does, and is told they can’t order' do
    @hauler.update!(visitor_view: :products)
    sign_in_as users(:ray)
    get '/jenny/farm-produce'

    assert_select '.card h3', text: 'Lychees'
    assert_select 'form', 0
    assert_select 'p', text: /can’t order from Jenny’s Gilroy Haul/
  end

  # Ordering

  test 'a Visitor can’t order, even by posting the form' do
    @hauler.update!(visitor_view: :products_and_prices)
    sign_in_as @visitor

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:produce), sizes(:bok_choy_bunch) => 1)
    end
    assert_response :not_found
  end

  test 'a signed-out Visitor can’t order' do
    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:produce), sizes(:bok_choy_bunch) => 1)
    end
    assert_redirected_to new_session_path
  end

  test 'a Removed Customer can’t order or change an existing Order' do
    order = Order.create!(user: users(:ray), haul: hauls(:produce))
    order.order_lines.create!(size: sizes(:bok_choy_bunch), quantity: 1)
    sign_in_as users(:ray)

    assert_no_difference -> { Order.count } do
      post orders_path, params: order_params(hauls(:midweek), {})
    end
    assert_response :not_found

    line = order.order_lines.first
    patch order_path(order), params: { order: { order_lines_attributes: [{ id: line.id, quantity: 5 }] } }

    assert_response :not_found
    assert_equal 1, line.reload.quantity
  end

  # The setting

  test 'the Owner chooses what Visitors see' do
    sign_in_as users(:jenny)
    get edit_hauler_path(@hauler)

    assert_select 'input[type=radio][name=?]', 'hauler[visitor_view]', 3

    patch hauler_path(@hauler), params: { hauler: { visitor_view: 'products' } }

    assert_predicate @hauler.reload, :visitor_view_products?
  end

  private

  def order_params(haul, quantities)
    lines = quantities.map { |size, quantity| { size_id: size.id, quantity: } }
    { order: { haul_id: haul.id, order_lines_attributes: lines } }
  end
end
