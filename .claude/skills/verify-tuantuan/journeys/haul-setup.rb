# frozen_string_literal: true

# Feature: features/haul-setup.md
name = "Verify haul #{Time.now.strftime('%H%M%S')}"
close = Time.now + (3 * 24 * 3600)

sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: 'ab'
fill_in 'Cutoff', with: close
nav 'Create Haul', text: 'Name is too short'
snap 'name-too-short'

fill_in 'Name', with: name
fill_in 'Cutoff', with: close
nav 'Create Haul', heading: name
expect_text 'status: draft', 'a new haul starts as a draft'
snap 'haul-created'

within('form.card') do
  fill_in 'Name', with: 'Leaflet'
  attach_file 'Photos', File.expand_path('test/fixtures/files/notes.txt')
  fill_in 'product_sizes_attributes_0_name', with: 'Sheet'
  fill_in 'product_sizes_attributes_0_price', with: '1'
end
nav 'Add Product', text: 'Photos must be PNG, GIF, JPEG, WebP or HEIC'
check(find('form.card').has_field?('Name', with: 'Leaflet'), 'the refused Product keeps what was typed')
snap 'non-image-refused'

within('form.card') do
  fill_in 'Name', with: 'Persimmons'
  fill_in 'Limit', with: 4
  attach_file 'Photos', File.expand_path('test/fixtures/files/persimmons.png')
  fill_in 'product_sizes_attributes_0_name', with: 'Full box'
  fill_in 'product_sizes_attributes_0_price', with: '45'
  fill_in 'product_sizes_attributes_1_name', with: 'Half box'
  fill_in 'product_sizes_attributes_1_price', with: '25'
  fill_in 'product_sizes_attributes_1_units', with: '0.5'
end
nav 'Add Product', text: 'Persimmons added'
within('.card', text: 'Persimmons') do
  expect_text 'limit 4', 'product shows its limit'
  expect_text(/Full box \(uses 1\)\s+\$45\.00/, 'full box Size with its price')
  expect_text(/Half box \(uses 0\.5\)\s+\$25\.00/, 'half box Size uses half a box')
end
# The thumbnail is a variant generated on first request, so give it a moment to load.
rendered = page.has_css?('.card img') && 10.times.any? do
  evaluate_script("[...document.querySelectorAll('.card img')].every(i => i.complete && i.naturalWidth > 0)") ||
    (sleep(0.5) && false)
end
check(rendered, 'product shows its uploaded photo, and it actually renders')

within('form.card') do
  fill_in 'Name', with: 'Honey'
  attach_file 'Photos', File.expand_path('test/fixtures/files/persimmons.heic')
  fill_in 'product_sizes_attributes_0_name', with: 'Jar'
  fill_in 'product_sizes_attributes_0_price', with: '12'
end
nav 'Add Product', text: 'Honey added'
# HEIC is what iPhone Photos stores; browsers can't show it, so the thumbnail must be converted.
heic_rendered = 10.times.any? do
  evaluate_script("(() => { const i = [...document.querySelectorAll('.card img')]; " \
                  "return i.length === 2 && i.every(x => x.complete && x.naturalWidth > 0) })()") || (sleep(0.5) && false)
end
check(heic_rendered, 'an HEIC photo shows as a thumbnail the browser can display')
snap 'products-added'

nav 'Open for orders', text: 'Haul is open for orders'
expect_text 'status: open', 'haul status is now open'
check(page.has_no_button?('Open for orders'), 'the open button is gone once open')
snap 'haul-opened'

state = db(<<~RUBY)
  h = Haul.find_by!(name: #{name.dump})
  img = h.products.first.images.first
  print({ status: h.status, leaflet: h.products.exists?(name: 'Leaflet'),
          products: h.products.map { |p| [p.name, p.limit&.to_s, p.images.count, p.sizes.map { |s| [s.name, s.price_cents, s.units.to_s] }] },
          image_on_disk: img.service.exist?(img.key) }.to_json)
RUBY
check(state['status'] == 'open', 'database: haul is open')
check(state['leaflet'] == false, 'database: the refused non-image Product was not saved')
check(state['products'] == [['Persimmons', '4.0', 1, [['Full box', 4500, '1.0'], ['Half box', 2500, '0.5']]],
                            ['Honey', nil, 1, [['Jar', 1200, '1.0']]]],
      "database: both Products with limits, photo count, and Sizes with prices (got #{state['products']})")
check(state['image_on_disk'] == true, "database: uploaded image exists in this run's storage")
