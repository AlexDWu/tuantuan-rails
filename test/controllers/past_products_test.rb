# frozen_string_literal: true

require 'test_helper'

# "Add from history": while setting up a Haul, the Crew search everything the
# Hauler has offered before and bring a Product back with its photo, Sizes and
# last prices (ADR 0008).
class PastProductsTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:upcoming)
    # Lychees were also offered last week, cheaper. This Saturday's are the latest.
    hauls(:closed).products.create!(name: 'lychees', sizes_attributes: [{ name: 'Full box', price: '40' }])
    products(:lychees).images.attach(io: file_fixture('persimmons.png').open, filename: 'lychees.png')
  end

  test 'searching by name shows the most recent Product for each name, with its last prices' do
    sign_in_as users(:jenny)

    get haul_past_products_path(@haul, q: 'lych')

    assert_response :success
    assert_select '.card', count: 1
    assert_select '.card', text: /Lychees/ do
      assert_select 'li', text: /Full box.*\$45\.00/m
      assert_select 'li', text: /Half box.*\$25\.00/m
      assert_select 'img[alt=Lychees]'
      assert_select 'button', text: 'Add Lychees'
    end
    assert_select '.card', text: /\$40\.00/, count: 0
  end

  test 'with no search, lists every past Product once, newest first' do
    sign_in_as users(:jenny)

    get haul_past_products_path(@haul)

    assert_equal ['Bok choy', 'Eggs', 'Lychees', 'Melon', 'Persimmons'], css_select('.card h3').map(&:text).sort
  end

  test 'only searches this Hauler’s Products' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Farm', link_name: 'alice-farm')
    other.save!
    other.hauls.create!(name: 'Alice market', cutoff: 20.days.from_now)
         .products.create!(name: 'Lychees deluxe', sizes_attributes: [{ name: 'Box', price: '99' }])
    sign_in_as users(:jenny)

    get haul_past_products_path(@haul, q: 'lychees')

    assert_select '.card h3', text: 'Lychees'
    assert_select '.card h3', text: 'Lychees deluxe', count: 0
  end

  test 'a Product already in this Haul is marked instead of offered again' do
    sign_in_as users(:jenny)

    get haul_past_products_path(hauls(:produce), q: 'melon')

    assert_select '.card', text: /Melon/ do
      assert_select 'button', text: 'Add Melon'
    end

    hauls(:produce).products.create!(name: 'Melon', sizes_attributes: [{ name: 'Whole', price: '9' }])
    get haul_past_products_path(hauls(:produce), q: 'melon')

    assert_select '.card', text: /Melon/ do
      assert_select 'button', count: 0
      assert_select 'p', text: 'Already in this Haul'
    end
  end

  test 'bringing a Product back adds a copy with its photo, Sizes and last prices' do
    sign_in_as users(:jenny)

    assert_difference -> { @haul.products.count } do
      post haul_past_products_path(@haul), params: { product_id: products(:lychees).id }
    end

    assert_redirected_to haul_path(@haul)
    follow_redirect!

    assert_select '.card', text: /Lychees/ do
      assert_select 'li', text: /Half box.*uses 0\.5\).*\$25\.00/m
      assert_select 'img[alt=Lychees]'
    end

    lychees = @haul.products.find_by!(name: 'Lychees')

    assert_equal products(:lychees), lychees.copied_from
    assert_equal products(:lychees).images.map(&:blob_id), lychees.images.map(&:blob_id)
    assert_equal [['Full box', 4500], ['Half box', 2500]], lychees.sizes.map { |s| [s.name, s.price_cents] }.sort
  end

  test 'someone not on the Crew cannot search or bring back Products' do
    sign_in_as users(:alice)

    get haul_past_products_path(@haul, q: 'lych')

    assert_response :not_found

    assert_no_difference -> { Product.count } do
      post haul_past_products_path(@haul), params: { product_id: products(:lychees).id }
    end
    assert_response :not_found
  end

  test 'cannot bring back another Hauler’s Product' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Farm', link_name: 'alice-farm')
    other.save!
    theirs = other.hauls.create!(name: 'Alice market', cutoff: 2.days.from_now)
                  .products.create!(name: 'Figs', sizes_attributes: [{ name: 'Basket', price: '8' }])
    sign_in_as users(:jenny)

    assert_no_difference -> { Product.count } do
      post haul_past_products_path(@haul), params: { product_id: theirs.id }
    end
    assert_response :not_found
  end

  test 'the Haul page links to adding from history' do
    sign_in_as users(:jenny)
    get haul_path(@haul)

    assert_select 'form[action=?][method=get]', haul_past_products_path(@haul) do
      assert_select 'input[name=q]'
    end
  end
end
