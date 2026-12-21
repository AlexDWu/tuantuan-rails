# frozen_string_literal: true

require 'test_helper'

class ProductsControllerTest < ActionDispatch::IntegrationTest
  test 'adds a Product with Sizes, prices and how much of the Product each uses' do
    sign_in_as users(:jenny)
    haul = hauls(:upcoming)

    post haul_products_path(haul), params: product_params(
      name: 'Persimmons', limit: '3',
      sizes: [{ name: 'Full box', price: '45', units: '1' }, { name: 'Half box', price: '24.50', units: '0.5' }]
    )

    assert_redirected_to haul_path(haul)
    follow_redirect!

    assert_select '.card', text: /Persimmons/ do
      assert_select 'li', text: /Full box.*uses 1\).*\$45\.00/m
      assert_select 'li', text: /Half box.*uses 0\.5\).*\$24\.50/m
      assert_select 'span', text: 'limit 3'
    end
    product = haul.products.find_by!(name: 'Persimmons')

    sizes = product.sizes.map { |size| [size.name, size.price_cents, size.units] }

    assert_equal [['Full box', 4500, 1], ['Half box', 2450, 0.5]], sizes
  end

  test 'a Product needs at least one Size' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Product.count } do
      post haul_products_path(hauls(:upcoming)), params: product_params(name: 'Persimmons', sizes: [{}])
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /needs at least one Size/
  end

  test 'rejects a price that is not money' do
    sign_in_as users(:jenny)

    assert_no_difference -> { Product.count } do
      post haul_products_path(hauls(:upcoming)),
           params: product_params(name: 'Persimmons', sizes: [{ name: 'Box', price: 'lots', units: '1' }])
    end
    assert_response :unprocessable_content
  end

  test 'adds a Product to an open Haul, and Customers can order it straight away' do
    sign_in_as users(:jenny)
    haul = hauls(:produce)
    post haul_products_path(haul),
         params: product_params(name: 'Figs', sizes: [{ name: 'Basket', price: '8', units: '1' }])

    assert_redirected_to haul_path(haul)

    sign_in_as users(:alice)
    get edit_order_path(orders(:alice_produce))

    assert_select '.card', text: /Figs/ do
      assert_select 'label', text: /Basket\s+\$8\.00/
    end
  end

  test 'edits a Size’s price' do
    sign_in_as users(:jenny)
    product = products(:lychees)

    patch haul_product_path(product.haul, product), params: { product: { sizes_attributes: {
      '0' => { id: sizes(:lychees_full_box).id, price: '50' }
    } } }

    assert_redirected_to haul_path(product.haul)
    assert_equal 5000, sizes(:lychees_full_box).reload.price_cents
  end

  test 'editing a Product keeps its photos, and new photos are added to them' do
    sign_in_as users(:jenny)
    product = products(:lychees)
    product.images.attach(io: file_fixture('persimmons.png').open, filename: 'lychees.png')
    get edit_haul_product_path(product.haul, product)
    kept = css_select('input[type=hidden][name="product[images][]"]').pluck('value')

    patch haul_product_path(product.haul, product), params: { product: {
      images: ['', *kept, fixture_file_upload('persimmons.png', 'image/png')],
      sizes_attributes: { '0' => { id: sizes(:lychees_full_box).id, price: '50' } }
    } }

    assert_redirected_to haul_path(product.haul)
    assert_equal(%w[lychees.png persimmons.png], product.reload.images.map { |image| image.filename.to_s })
  end

  test 'refuses a photo that is not an image and says why' do
    sign_in_as users(:jenny)
    params = product_params(name: 'Persimmons', sizes: [{ name: 'Full box', price: '45', units: '1' }])
    params[:product][:images] = [fixture_file_upload('notes.txt', 'text/plain')]

    assert_no_difference -> { Product.count } do
      post haul_products_path(hauls(:upcoming)), params:
    end
    assert_response :unprocessable_content
    assert_select '[role=alert]', text: /Photos must be PNG, GIF, JPEG, WebP or HEIC/
    assert_select 'form.card input[name="product[name]"][value="Persimmons"]'
  end

  test 'accepts WebP and HEIC photos, and makes thumbnails browsers can show' do
    sign_in_as users(:jenny)
    haul = hauls(:upcoming)

    %w[persimmons.webp persimmons.heic].each do |file|
      params = product_params(name: file, sizes: [{ name: 'Full box', price: '45', units: '1' }])
      params[:product][:images] = [fixture_file_upload(file)]
      post(haul_products_path(haul), params:)

      assert_redirected_to haul_path(haul)
      thumb = haul.products.find_by!(name: file).images.first.variant(:standard).processed

      assert_includes %w[image/webp image/png], thumb.image.blob.content_type, file
    end
  end

  test 'goes by the photo’s image signature over the type the browser declared' do
    sign_in_as users(:jenny)
    params = product_params(name: 'Persimmons', sizes: [{ name: 'Full box', price: '45', units: '1' }])
    params[:product][:images] = [fixture_file_upload('persimmons.png', 'text/plain')]

    post(haul_products_path(hauls(:upcoming)), params:)

    assert_redirected_to haul_path(hauls(:upcoming))
    assert_equal 'image/png', hauls(:upcoming).products.find_by!(name: 'Persimmons').images.first.content_type
  end

  test 'the haul page leaves out a stored file that is not an image' do
    sign_in_as users(:jenny)
    product = products(:lychees)
    product.images.attach(io: file_fixture('notes.txt').open, filename: 'notes.txt', content_type: 'text/plain')
    product.save!(validate: false)

    get haul_path(product.haul)

    assert_response :success
    assert_select 'a[href*="notes.txt"]', count: 0
    assert_select '.card', text: /Lychees/ do
      assert_select 'img', count: 0
    end
  end

  test 'cannot add Products to someone else’s Haul' do
    sign_in_as users(:alice)

    assert_no_difference -> { Product.count } do
      post haul_products_path(hauls(:produce)),
           params: product_params(name: 'Figs', sizes: [{ name: 'Basket', price: '8', units: '1' }])
    end
    assert_response :not_found
  end

  private

  def product_params(name:, sizes:, limit: nil)
    { product: { name:, limit:, sizes_attributes: sizes.each_with_index.to_h { |size, i| [i.to_s, size] } } }
  end
end
