# frozen_string_literal: true

# Feature: features/haul-setup.md
name = "Verify haul #{Time.now.strftime('%H%M%S')}"
close = Time.now + (3 * 24 * 3600)

sign_in_as 'jenny@example.com'
nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: 'ab'
fill_in 'Close time', with: close
nav 'Create Haul', text: 'Name is too short'
snap 'name-too-short'

fill_in 'Name', with: name
fill_in 'Close time', with: close
nav 'Create Haul', heading: name
expect_text 'status: draft', 'a new haul starts as a draft'
snap 'haul-created'

within('form.card') do
  fill_in 'Name', with: 'Leaflet'
  attach_file 'Images', File.expand_path('test/fixtures/files/notes.txt')
end
nav 'Create Item', text: 'Images must be PNG, GIF, JPEG, WebP or HEIC'
check(find('form.card').has_field?('Name', with: 'Leaflet'), 'the refused item keeps what was typed')
snap 'non-image-refused'

within('form.card') do
  fill_in 'Name', with: 'Persimmons'
  fill_in 'Max quantity', with: 4
  attach_file 'Images', File.expand_path('test/fixtures/files/persimmons.png')
end
nav 'Create Item', text: 'max quantity: 4'
expect_text 'Persimmons', 'item appears on the haul page'
# The thumbnail is a variant generated on first request, so give it a moment to load.
rendered = page.has_css?('.card img') && 10.times.any? do
  evaluate_script("[...document.querySelectorAll('.card img')].every(i => i.complete && i.naturalWidth > 0)") ||
    (sleep(0.5) && false)
end
check(rendered, 'item shows its uploaded image, and it actually renders')

within('form.card') do
  fill_in 'Name', with: 'Honey'
  attach_file 'Images', File.expand_path('test/fixtures/files/persimmons.heic')
end
nav 'Create Item', text: 'Honey'
# HEIC is what iPhone Photos stores; browsers can't show it, so the thumbnail must be converted.
heic_rendered = 10.times.any? do
  evaluate_script("(() => { const i = [...document.querySelectorAll('.card img')]; " \
                  "return i.length === 2 && i.every(x => x.complete && x.naturalWidth > 0) })()") || (sleep(0.5) && false)
end
check(heic_rendered, 'an HEIC upload shows as a thumbnail the browser can display')
snap 'items-added'

nav 'Open for orders', text: 'Haul is open for orders'
expect_text 'status: open', 'haul status is now open'
check(page.has_no_button?('Open for orders'), 'the open button is gone once open')
snap 'haul-opened'

state = db(<<~RUBY)
  h = Haul.find_by!(name: #{name.dump})
  img = h.items.order(:id).first.images.first
  print({ status: h.status, leaflet: h.items.exists?(name: 'Leaflet'), items: h.items.order(:id).map { |i| [i.name, i.max_quantity, i.images.count] },
          image_on_disk: img.service.exist?(img.key) }.to_json)
RUBY
check(state['status'] == 'open', 'database: haul is open')
check(state['leaflet'] == false, 'database: the refused non-image item was not saved')
check(state['items'] == [['Persimmons', 4, 1], ['Honey', nil, 1]], 'database: both items with limits and image count')
check(state['image_on_disk'] == true, "database: uploaded image exists in this run's storage")
