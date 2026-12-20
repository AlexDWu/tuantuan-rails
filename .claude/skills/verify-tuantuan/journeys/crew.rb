# frozen_string_literal: true

# Feature: features/crew.md
stamp = Time.now.to_i % 10_000_000
daughter_phone = format('+1415%07d', (stamp + 3) % 10_000_000)
typed_phone = "(#{daughter_phone[2, 3]}) #{daughter_phone[5, 3]}-#{daughter_phone[8, 4]}"
hauler_name = 'Jenny’s Gilroy Haul'
haul_name = "Weekday greens #{stamp}"
renamed = "Sunday market #{stamp}"

# Jenny, the Owner, starts a Haul for this run, then adds her daughter by
# phone number before the daughter has ever signed in.
sign_in_as 'jenny'
nav hauler_name, heading: hauler_name
nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: haul_name
fill_in 'Close time', with: Time.now + (3 * 24 * 3600)
nav 'Create Haul', heading: haul_name
nav hauler_name, heading: hauler_name
nav 'Crew', heading: 'Crew'
expect_text 'Lily', 'the Crew page lists the Crew already there'
snap 'owner-crew-page'

fill_in 'Phone number', with: 'my daughter'
nav 'Add to Crew', text: 'That doesn’t look like a phone number'
snap 'not-a-phone-number'

fill_in 'Phone number', with: typed_phone
nav 'Add to Crew', text: "#{daughter_phone} is on the Crew."
expect_text 'Not signed in yet', 'the daughter is listed before she has signed in'
snap 'daughter-added'

# The daughter signs in on her own phone, names herself, and edits a Haul.
sign_in_as daughter_phone, name: 'Daughter'
expect_text hauler_name, 'My Haulers shows the Hauler she is Crew for'
snap 'daughter-my-haulers'
nav hauler_name, heading: hauler_name
check(page.has_no_button?('Delete Hauler'), 'Crew are not offered Delete Hauler')
nav haul_name, heading: haul_name
nav 'Edit', heading: 'Edit'
fill_in 'Name', with: renamed
nav 'Update Haul', heading: renamed
snap 'daughter-edited-haul'
haul_path = URI(page.current_url).path

nav hauler_name, heading: hauler_name
nav 'Crew', heading: 'Crew'
check(page.has_no_button?('Add to Crew') && page.has_no_button?('Remove'),
      'Crew see the Crew but have no Add or Remove controls')
snap 'daughter-crew-page'

edited = db("print Haul.find_by(name: #{renamed.dump})&.slice(:name, :status).to_json")
check(edited == { 'name' => renamed, 'status' => 'draft' }, 'database: the daughter’s rename of the Haul saved')
crew = db(<<~RUBY)
  print Hauler.find_by!(link_name: 'jenny').crew_memberships.joins(:user).order(:id).pluck('users.name', 'users.phone', :role).to_json
RUBY
check(crew.include?(['Daughter', daughter_phone, 'crew']), 'database: the daughter is on the Crew with the crew role')

# Jenny removes her again, and she loses access.
sign_in_as 'jenny'
nav hauler_name, heading: hauler_name
nav 'Crew', heading: 'Crew'
accept_confirm { within('li', text: 'Daughter') { click_on 'Remove' } }
expect_text 'Daughter is off the Crew.', 'the Owner removes the daughter'
snap 'daughter-removed'

sign_in_as daughter_phone
visit haul_path
expect_text "The page you were looking for doesn't exist", 'a removed Crew member gets a 404 for the Haul'
snap 'removed-crew-404'

crew_after = db(<<~RUBY)
  print Hauler.find_by!(link_name: 'jenny').crew_memberships.joins(:user).where(users: { phone: #{daughter_phone.dump} }).count.to_json
RUBY
check(crew_after.zero?, 'database: the daughter is no longer on the Crew')

