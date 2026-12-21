# frozen_string_literal: true

require 'test_helper'

class HaulsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
    @haul = hauls(:produce)
  end

  # The Owner, on the Crew

  test 'the Hauler page lists its Hauls to the Owner' do
    sign_in_as users(:jenny)
    get hauler_path(@hauler)

    assert_response :success
    assert_select 'a', text: 'Farm produce'
    assert_select 'a', text: 'Midweek persimmons'
  end

  test 'the Owner creates a draft Haul under the Hauler' do
    sign_in_as users(:jenny)

    assert_difference -> { @hauler.hauls.count } do
      post hauler_hauls_path(@hauler), params: { haul: { name: 'Market day', cutoff: 2.days.from_now } }
    end
    haul = Haul.last

    assert_redirected_to haul_path(haul)
    assert_predicate haul, :draft?
  end

  test 'a link name made from a rejected name is made again from the corrected one' do
    sign_in_as users(:jenny)
    post hauler_hauls_path(@hauler), params: { haul: { name: 'ab', link_name: '', cutoff: 2.days.from_now } }

    assert_response :unprocessable_content
    link_name = css_select('input[name="haul[link_name]"]').first['value'].to_s

    assert_equal '', link_name

    post hauler_hauls_path(@hauler), params: { haul: { name: 'Abalone', link_name:, cutoff: 2.days.from_now } }

    assert_equal 'abalone', Haul.last.link_name
  end

  test 'the Owner edits a Haul' do
    sign_in_as users(:jenny)
    get edit_haul_path(@haul)

    assert_response :success

    patch haul_path(@haul), params: { haul: { name: 'Saturday produce' } }

    assert_redirected_to haul_path(@haul)
    assert_equal 'Saturday produce', @haul.reload.name
  end

  test 'shows a Haul to the Owner' do
    sign_in_as users(:jenny)
    get haul_path(@haul)

    assert_response :success
    assert_select 'a', text: @hauler.name
  end

  test 'the Owner opens a draft Haul for orders' do
    sign_in_as users(:jenny)
    haul = hauls(:upcoming)

    patch open_haul_path(haul)

    assert_redirected_to haul_path(haul)
    assert_predicate haul.reload, :open?
  end

  test 'the Owner deletes a Haul' do
    sign_in_as users(:jenny)
    haul = hauls(:upcoming)

    delete haul_path(haul)

    assert_redirected_to hauler_path(@hauler)
    assert_not Haul.exists?(haul.id)
  end

  # Someone not on the Crew

  test 'a non-Crew person cannot see the Hauler page' do
    sign_in_as users(:alice)
    get hauler_path(@hauler)

    assert_response :not_found
  end

  test 'a non-Crew person cannot create a Haul under the Hauler' do
    sign_in_as users(:alice)

    get new_hauler_haul_path(@hauler)

    assert_response :not_found

    assert_no_difference -> { Haul.count } do
      post hauler_hauls_path(@hauler), params: { haul: { name: 'Sneaky haul', cutoff: 2.days.from_now } }
    end
    assert_response :not_found
  end

  test 'a non-Crew person cannot see or edit a Haul' do
    sign_in_as users(:alice)

    get haul_path(@haul)

    assert_response :not_found

    get edit_haul_path(@haul)

    assert_response :not_found

    patch haul_path(@haul), params: { haul: { name: 'Hijacked' } }

    assert_response :not_found
    assert_equal 'Farm produce', @haul.reload.name
  end

  test 'a non-Crew person cannot open or delete a Haul' do
    sign_in_as users(:alice)
    haul = hauls(:upcoming)

    patch open_haul_path(haul)

    assert_response :not_found
    assert_predicate haul.reload, :draft?

    delete haul_path(haul)

    assert_response :not_found
    assert Haul.exists?(haul.id)
  end

  # Links

  test 'redirects old /runs URLs to /hauls' do
    get "/runs/#{@haul.id}"

    assert_redirected_to "/hauls/#{@haul.id}"
  end
end
