# frozen_string_literal: true

require 'test_helper'

# A new Haul can start as a copy of any earlier Haul of the same Hauler
# (ADR 0008): its Products, Sizes, prices and photos come along, and each copy
# remembers what it was copied from.
class HaulCopiesTest < ActionDispatch::IntegrationTest
  setup do
    @hauler = haulers(:jenny)
    @source = hauls(:produce)
    products(:lychees).images.attach(io: file_fixture('persimmons.png').open, filename: 'lychees.png')
  end

  test 'the new Haul page offers every earlier Haul to copy' do
    sign_in_as users(:jenny)
    get new_hauler_haul_path(@hauler)

    assert_response :success
    assert_select 'select[name=?]', 'haul[copied_from_id]' do
      assert_select 'option', text: 'Start from scratch'
      assert_select 'option', text: /Farm produce/
      assert_select 'option', text: /Last week's market/
    end
  end

  test 'copying a Haul brings its Products, Sizes, prices and photos into a new draft' do
    sign_in_as users(:jenny)

    post hauler_hauls_path(@hauler), params: { haul: {
      name: 'This Saturday', close_time: 7.days.from_now, copied_from_id: @source.id
    } }

    copy = @hauler.hauls.find_by!(name: 'This Saturday')

    assert_redirected_to haul_path(copy)
    assert_predicate copy, :draft?
    assert_equal @source, copy.copied_from

    follow_redirect!

    assert_select '.card', text: /Lychees/ do
      assert_select 'li', text: /Full box.*\$45\.00/m
      assert_select 'li', text: /Half box.*uses 0\.5\).*\$25\.00/m
      assert_select 'span', text: 'limit 4'
      assert_select 'img[alt=Lychees]'
    end
    lychees = copy.products.find_by!(name: 'Lychees')

    assert_select 'a[href=?]', edit_haul_product_path(copy, lychees), text: 'Edit Lychees'
    assert_select '.card h3', text: 'Bok choy'
    assert_select '.card h3', text: 'Eggs'
  end

  test 'each copied Product links to its source and shares the same stored photo' do
    sign_in_as users(:jenny)

    post hauler_hauls_path(@hauler), params: { haul: {
      name: 'This Saturday', close_time: 7.days.from_now, copied_from_id: @source.id
    } }

    copy = @hauler.hauls.find_by!(name: 'This Saturday')
    lychees = copy.products.find_by!(name: 'Lychees')

    assert_equal products(:lychees), lychees.copied_from
    assert_equal products(:lychees).images.map(&:blob_id), lychees.images.map(&:blob_id)
    assert_equal [['Full box', 4500, 1], ['Half box', 2500, 0.5]],
                 lychees.sizes.map { |size| [size.name, size.price_cents, size.units] }.sort
    assert_empty copy.orders, 'Orders are not copied'
  end

  test 'deleting the source Haul leaves the copy and its photos alone' do
    sign_in_as users(:jenny)
    post hauler_hauls_path(@hauler), params: { haul: {
      name: 'This Saturday', close_time: 7.days.from_now, copied_from_id: @source.id
    } }
    copy = @hauler.hauls.find_by!(name: 'This Saturday')

    delete haul_path(@source)

    lychees = copy.reload.products.find_by!(name: 'Lychees')

    assert_nil copy.copied_from
    assert_nil lychees.copied_from
    assert_predicate lychees.images.first.blob, :persisted?
    assert lychees.images.first.service.exist?(lychees.images.first.key)
  end

  test 'creating from scratch still makes an empty draft' do
    sign_in_as users(:jenny)

    post hauler_hauls_path(@hauler), params: { haul: {
      name: 'Fresh start', close_time: 7.days.from_now, copied_from_id: ''
    } }

    haul = @hauler.hauls.find_by!(name: 'Fresh start')

    assert_predicate haul, :draft?
    assert_nil haul.copied_from
    assert_empty haul.products
  end

  test 'a copy that fails validation copies nothing and shows the form again' do
    sign_in_as users(:jenny)

    assert_no_difference %w[Haul.count Product.count Size.count] do
      post hauler_hauls_path(@hauler), params: { haul: { name: 'ab', close_time: 7.days.from_now,
                                                         copied_from_id: @source.id } }
    end
    assert_response :unprocessable_content
    assert_select 'option[selected]', text: /Farm produce/
  end

  test 'a Haul page links to copying it' do
    sign_in_as users(:jenny)
    get haul_path(@source)

    assert_select 'a[href=?]', new_hauler_haul_path(@hauler, copy_from: @source.id), text: 'Copy this Haul'

    get new_hauler_haul_path(@hauler, copy_from: @source.id)

    assert_select 'option[selected]', text: /Farm produce/
  end

  test 'cannot copy another Hauler’s Haul' do
    other = Hauler.start(owner: users(:alice), name: 'Alice’s Farm', link_name: 'alice-farm')
    other.save!
    secret = other.hauls.create!(name: 'Alice secret', close_time: 2.days.from_now)
    sign_in_as users(:jenny)

    assert_no_difference -> { Haul.count } do
      post hauler_hauls_path(@hauler), params: { haul: {
        name: 'Stolen', close_time: 7.days.from_now, copied_from_id: secret.id
      } }
    end
    assert_response :not_found
  end
end
