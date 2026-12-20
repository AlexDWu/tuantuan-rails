# frozen_string_literal: true

require 'test_helper'

class HashControllerTest < ActionDispatch::IntegrationTest
  test 'requires sign-in' do
    get "/#{hauls(:produce).sqid}"

    assert_redirected_to new_session_path
  end

  test 'a new Customer gets a quantity for every Size' do
    sign_in_as users(:jenny)
    get "/#{hauls(:produce).sqid}"

    assert_response :success
    assert_select 'form[action=?]', orders_path
    assert_select 'input[name*=quantity]', 4
    assert_select '[data-order-total-target=total]', text: '$0.00'
  end

  test 'an existing order gets lines for Products added after it was placed' do
    sign_in_as users(:bob)
    get "/#{hauls(:produce).sqid}"

    assert_response :success
    assert_select 'form[action=?]', order_path(orders(:bob_produce))
    assert_select 'input[type=hidden][name*=size_id][value=?]', sizes(:eggs_dozen).id.to_s
  end

  test 'a draft haul is not open for orders' do
    sign_in_as users(:bob)
    get "/#{hauls(:upcoming).sqid}"

    assert_response :success
    assert_select 'form', 0
    assert_select 'p', text: /not open for orders yet/
  end

  test 'a closed haul is not open for orders' do
    sign_in_as users(:bob)
    get "/#{hauls(:closed).sqid}"

    assert_response :success
    assert_select 'form', 0
    assert_select 'p', text: /closed for orders/
  end

  test 'an unknown link is not found' do
    sign_in_as users(:bob)
    get '/zzzzzz'

    assert_response :not_found
  end
end
