# frozen_string_literal: true

# Feature: features/hauler-setup.md
stamp = Time.now.to_i % 10_000_000
owner_phone = format('+1415%07d', (stamp + 2) % 10_000_000)
link_name = "mei-#{stamp}"
hauler_name = "Mei’s Orchard #{stamp}"
haul_name = "Saturday apples #{stamp}"

# A new person starts out with no Hauler.
sign_in_as owner_phone, name: 'Mei'
expect_text 'My Haulers', 'a new person lands on My Haulers'
expect_text 'You don’t run a Hauler yet', 'with no Hauler yet'
snap 'no-hauler-yet'

nav 'New Hauler', heading: 'New Hauler'
fill_in 'Name', with: hauler_name
fill_in 'Link name', with: 'session'
nav 'Create Hauler', text: 'Link name is reserved'
snap 'link-name-reserved'

fill_in 'Link name', with: 'jenny'
nav 'Create Hauler', text: 'Link name has already been taken'
snap 'link-name-taken'

fill_in 'Link name', with: link_name
nav 'Create Hauler', heading: hauler_name
expect_text 'You’re its Owner', 'creating the Hauler makes them its Owner'
expect_text 'Owner: Mei', 'the Hauler page names Mei as Owner'
expect_text 'No Hauls yet', 'a new Hauler has no Hauls'
snap 'hauler-created'
hauler_path = URI(page.current_url).path

nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: haul_name
fill_in 'Close time', with: Time.now + (3 * 24 * 3600)
nav 'Create Haul', heading: haul_name
expect_text 'status: draft', 'the new Haul starts as a draft'
expect_text hauler_name, 'the Haul page shows which Hauler it belongs to'
snap 'haul-created'
haul_path = URI(page.current_url).path

nav hauler_name, heading: hauler_name
expect_text haul_name, 'the Hauler page lists the new Haul'
snap 'hauler-lists-haul'

# Someone not on the Crew can't see or manage it.
sign_in_as 'alice'
visit hauler_path
expect_text "The page you were looking for doesn't exist", 'a non-Crew person gets a 404 for the Hauler page'
snap 'non-crew-hauler-404'
visit "#{haul_path}/edit"
expect_text "The page you were looking for doesn't exist", 'a non-Crew person gets a 404 for editing the Haul'
snap 'non-crew-haul-edit-404'
check(page.has_no_text?(hauler_name), 'the 404 does not leak the Hauler name')

state = db(<<~RUBY)
  h = Hauler.find_by!(link_name: #{link_name.dump})
  print({ name: h.name, crew: h.crew_memberships.map { |m| [m.user.name, m.user.phone, m.role] },
          hauls: h.hauls.map { |haul| [haul.name, haul.status] } }.to_json)
RUBY
check(state['name'] == hauler_name, 'database: Hauler saved with its name and link name')
check(state['crew'] == [['Mei', owner_phone, 'owner']], 'database: Mei is the only Crew member, as owner')
check(state['hauls'] == [[haul_name, 'draft']], 'database: the draft Haul belongs to the Hauler')
