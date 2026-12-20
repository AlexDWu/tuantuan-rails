# frozen_string_literal: true

# Feature: features/haul-setup.md
name = "Verify haul #{Time.now.strftime('%H%M%S')}"
close = Time.now + (3 * 24 * 3600)

sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"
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
  fill_in 'Name', with: 'Persimmons'
  fill_in 'Max quantity', with: 4
  attach_file 'Images', File.expand_path('.claude/skills/verify-tuantuan/fixtures/persimmons.png')
end
nav 'Create Item', text: 'max quantity: 4'
expect_text 'Persimmons', 'item appears on the haul page'
# The thumbnail is a variant generated on first request, so give it a moment to load.
rendered = page.has_css?('.card img') && 10.times.any? do
  evaluate_script("[...document.querySelectorAll('.card img')].every(i => i.complete && i.naturalWidth > 0)") ||
    (sleep(0.5) && false)
end
check(rendered, 'item shows its uploaded image, and it actually renders')

within('form.card') { fill_in 'Name', with: 'Honey' }
nav 'Create Item', text: 'Honey'
snap 'items-added'

nav 'Open for orders', text: 'Haul is open for orders'
expect_text 'status: open', 'haul status is now open'
check(page.has_no_button?('Open for orders'), 'the open button is gone once open')
snap 'haul-opened'

state = db(<<~RUBY)
  h = Haul.find_by!(name: #{name.dump})
  img = h.items.order(:id).first.images.first
  print({ status: h.status, items: h.items.order(:id).map { |i| [i.name, i.max_quantity, i.images.count] },
          image_on_disk: img.service.exist?(img.key) }.to_json)
RUBY
check(state['status'] == 'open', 'database: haul is open')
check(state['items'] == [['Persimmons', 4, 1], ['Honey', nil, 0]], 'database: both items with limits and image count')
check(state['image_on_disk'] == true, "database: uploaded image exists in this run's storage")
