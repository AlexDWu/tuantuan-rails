# frozen_string_literal: true

require 'test_helper'

class HaulsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:produce)
  end

  test 'lists the signed-in Hauler’s hauls' do
    sign_in_as users(:jenny)
    get hauls_path

    assert_response :success
    assert_select 'a', text: @haul.name
  end

  test 'creates a draft haul' do
    sign_in_as users(:jenny)

    assert_difference -> { Haul.count } do
      post hauls_path, params: { haul: { name: 'Market day', close_time: 2.days.from_now } }
    end
    haul = Haul.last

    assert_redirected_to haul_path(haul)
    assert_equal 'draft', haul.status
    assert_equal users(:jenny), haul.user
  end

  test 'shows a haul to its Hauler' do
    sign_in_as users(:jenny)
    get haul_path(@haul)

    assert_response :success
  end

  test 'hides a haul from other users' do
    sign_in_as users(:alice)
    get haul_path(@haul)

    assert_response :not_found
  end

  test 'redirects old /runs URLs to /hauls' do
    get "/runs/#{@haul.id}"

    assert_redirected_to "/hauls/#{@haul.id}"
  end

  test 'opens a draft haul for orders' do
    sign_in_as users(:jenny)
    haul = hauls(:upcoming)

    patch open_haul_path(haul)

    assert_redirected_to haul_path(haul)
    assert_predicate haul.reload, :open?
  end

  test 'cannot open someone else’s haul' do
    sign_in_as users(:alice)
    haul = hauls(:upcoming)

    patch open_haul_path(haul)

    assert_response :not_found
    assert_predicate haul.reload, :draft?
  end
end
