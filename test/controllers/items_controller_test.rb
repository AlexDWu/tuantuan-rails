# frozen_string_literal: true

require 'test_helper'

class ItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @haul = hauls(:upcoming)
    sign_in users(:jenny)
  end

  test 'adds an item with an image' do
    assert_difference -> { @haul.items.count } do
      post haul_items_path(@haul),
           params: { item: { name: 'Persimmons', images: [fixture_file_upload('persimmons.png', 'image/png')] } }
    end

    assert_redirected_to haul_path(@haul)
    assert_predicate @haul.items.find_by(name: 'Persimmons').images, :attached?
  end

  test 'refuses a non-image upload and says why' do
    assert_no_difference -> { Item.count } do
      post haul_items_path(@haul),
           params: { item: { name: 'Persimmons', images: [fixture_file_upload('notes.txt', 'text/plain')] } }
    end

    assert_response :unprocessable_content
    assert_select 'form.card', text: /Images must be PNG, GIF, JPEG, WebP or HEIC/
    assert_select 'form.card input[name="item[name]"][value="Persimmons"]'
  end

  test 'the haul page still renders an item whose stored file is not an image' do
    item = items(:honey)
    item.images.attach(io: file_fixture('notes.txt').open, filename: 'notes.txt', content_type: 'text/plain')
    item.save!(validate: false)

    get haul_path(@haul)

    assert_response :success
    assert_select 'a[href*="notes.txt"]', count: 0
    assert_select 'img', count: 0
  end
end
