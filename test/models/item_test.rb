# frozen_string_literal: true

require 'test_helper'

class ItemTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile

  test 'accepts WebP and HEIC, and makes a thumbnail browsers can show' do
    %w[persimmons.webp persimmons.heic].each do |file|
      item = hauls(:upcoming).items.create!(name: file, images: [fixture_file_upload(file)])
      thumb = item.images.first.variant(:standard).processed

      assert_includes %w[image/webp image/png], thumb.image.blob.content_type, file
    end
  end

  test 'accepts PNG, GIF and JPEG images' do
    item = hauls(:upcoming).items.build(name: 'Persimmons')
    item.images.attach(fixture_file_upload('persimmons.png', 'image/png'))

    assert_predicate item, :valid?
  end

  test 'refuses a file that is not a PNG, GIF, JPEG, WebP or HEIC image' do
    item = hauls(:upcoming).items.build(name: 'Persimmons')
    item.images.attach(fixture_file_upload('notes.txt', 'text/plain'))

    assert_not item.valid?
    assert_includes item.errors.full_messages, 'Images must be PNG, GIF, JPEG, WebP or HEIC'
  end

  test 'goes by the file’s image signature over the type the browser declared' do
    item = hauls(:upcoming).items.build(name: 'Persimmons')
    item.images.attach(fixture_file_upload('persimmons.png', 'text/plain'))

    assert_predicate item, :valid?
    assert_equal 'image/png', item.images.first.content_type
  end
end
