# frozen_string_literal: true

# Feature: features/copy-haul.md (spec journey 1)
stamp = Time.now.strftime('%H%M%S')
last_week = "Last week #{stamp}"
this_week = "This week #{stamp}"

sign_in_as 'jenny'
nav "Jenny’s Gilroy Haul", heading: "Jenny’s Gilroy Haul"

# Last week's Haul, built through the UI so the journey owns it: Persimmons
# with a photo and two Sizes.
nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: last_week
fill_in 'Close time', with: Time.now - (24 * 3600)
nav 'Create Haul', heading: last_week
within('form.card') do
  fill_in 'Name', with: 'Persimmons'
  attach_file 'Photos', File.expand_path('.claude/skills/verify-tuantuan/fixtures/persimmons.png')
  fill_in 'product_sizes_attributes_0_name', with: 'Full box'
  fill_in 'product_sizes_attributes_0_price', with: '45'
  fill_in 'product_sizes_attributes_1_name', with: 'Half box'
  fill_in 'product_sizes_attributes_1_price', with: '25'
  fill_in 'product_sizes_attributes_1_units', with: '0.5'
end
nav 'Add Product', text: 'Persimmons added'
snap 'last-week'

# Copy it.
nav 'Copy this Haul', heading: 'New Haul'
check(find_field('Start from').value == db("print Haul.find_by!(name: #{last_week.dump}).id.to_json").to_s,
      "'Start from' is preselected to last week's Haul")
snap 'copy-form'
fill_in 'Name', with: this_week
fill_in 'Close time', with: Time.now + (6 * 24 * 3600)
nav 'Create Haul', heading: this_week
expect_text 'status: draft', 'the copy starts as a draft'
within('.card', text: 'Persimmons') do
  expect_text(/Full box \(uses 1\)\s+\$45\.00/, 'copied full box Size and price')
  expect_text(/Half box \(uses 0\.5\)\s+\$25\.00/, 'copied half box Size and price')
end
rendered = page.has_css?('.card img') && 10.times.any? do
  evaluate_script("[...document.querySelectorAll('.card img')].every(i => i.complete && i.naturalWidth > 0)") ||
    (sleep(0.5) && false)
end
check(rendered, 'the copied photo renders')
snap 'copied'

# Adjust: raise the full box price.
nav 'Edit Persimmons', heading: 'Edit Persimmons'
fill_in 'product_sizes_attributes_0_price', with: '48'
nav 'Save Product', text: 'Persimmons saved'
within('.card', text: 'Persimmons') do
  expect_text(/Full box \(uses 1\)\s+\$48\.00/, 'adjusted price shows')
  check(page.has_css?('img'), 'the photo is kept after editing')
end
snap 'adjusted'

# Add from history: bring back Lychees (Farm produce on a fresh run; a later
# run's copy is newer, and history shows the newest).
fill_in 'Search past Products', with: 'lych'
nav 'Search', heading: 'Add from history'
within('.card', text: 'Lychees') { expect_text(/Half box \(uses 0\.5\)\s+\$25\.00/, 'history shows last prices') }
snap 'history'
nav 'Add Lychees', text: 'Lychees added'
within('.card', text: 'Lychees') { expect_text(/Full box \(uses 1\)\s+\$45\.00/, 'Lychees back with its Sizes') }
snap 'lychees-added'

# Open it.
nav 'Open for orders', text: 'Haul is open for orders'
expect_text 'status: open', 'the copy is open'
snap 'opened'

state = db(<<~RUBY)
  src = Haul.find_by!(name: #{last_week.dump})
  h = Haul.find_by!(name: #{this_week.dump})
  pers = h.products.find_by!(name: 'Persimmons')
  ly = h.products.find_by!(name: 'Lychees')
  print({ status: h.status,
          copied_from: h.copied_from&.name,
          pers_from_src: pers.copied_from == src.products.first,
          same_blob: pers.images.map(&:blob_id) == src.products.first.images.map(&:blob_id),
          blob_count: ActiveStorage::Blob.where(id: pers.images.map(&:blob_id)).count,
          pers_sizes: pers.sizes.map { |s| [s.name, s.price_cents] }.sort,
          src_sizes: src.products.first.sizes.map { |s| [s.name, s.price_cents] }.sort,
          lychees_from_newest: ly.copied_from == h.hauler.past_products('lychees', excluding_haul: h).first,
          lychee_sizes: ly.sizes.map { |s| [s.name, s.price_cents] }.sort }.to_json)
RUBY
check(state['status'] == 'open', 'database: the copy is open')
check(state['copied_from'] == last_week, "database: the copy links to last week's Haul")
check(state['pers_from_src'] && state['same_blob'] && state['blob_count'] == 1,
      "database: copied Persimmons links to its source and re-uses the same stored photo (got #{state.slice('pers_from_src', 'same_blob', 'blob_count')})")
check(state['pers_sizes'] == [['Full box', 4800], ['Half box', 2500]] &&
      state['src_sizes'] == [['Full box', 4500], ['Half box', 2500]],
      "database: adjusted price on the copy only (got #{state.slice('pers_sizes', 'src_sizes')})")
check(state['lychees_from_newest'] &&
      state['lychee_sizes'] == [['Full box', 4500], ['Half box', 2500]],
      "database: Lychees brought back from the newest past Lychees, with its last prices (got #{state.slice('lychees_from_newest', 'lychee_sizes')})")
