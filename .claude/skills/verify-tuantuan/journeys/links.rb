# frozen_string_literal: true

# Feature: features/links.md
stamp = Time.now.to_i % 10_000_000
owner_phone = format('+1415%07d', (stamp + 3) % 10_000_000)
link_name = "kim-#{stamp}"
new_link_name = "kims-farm-#{stamp}"
hauler_name = "Kim’s Farm #{stamp}"
haul_name = 'Saturday plums'

# A Customer opens Jenny's page and sees only her open Hauls.
sign_in_as 'alice'
visit '/jenny'
expect_text 'Open Hauls', 'the Hauler page lists open Hauls'
expect_text 'Farm produce', 'an open Haul is listed'
expect_text 'Midweek persimmons', 'a second open Haul is listed alongside'
expect_no_text "Next week's market", 'a draft Haul is not listed'
expect_no_text "Last week's market", 'a closed Haul is not listed'
snap 'hauler-page'

nav 'Farm produce', heading: 'Farm produce'
check(URI(page.current_url).path == '/jenny/farm-produce', "the Haul opens at its readable link (#{page.current_url})")
expect_text 'Order by', 'the Haul link shows the order form'
snap 'haul-link'

# An old short link from the current app redirects to the readable link.
sqid = db("print Haul.find_by!(link_name: 'farm-produce').sqid.to_json")
visit "/#{sqid}"
check(URI(page.current_url).path == '/jenny/farm-produce', "/#{sqid} redirects to /jenny/farm-produce (#{page.current_url})")
expect_text 'Farm produce', 'the old short link lands on the Haul'
snap 'old-short-link'

# A closed Haul's link still helps: it says so, shows Alice's Order, and links back.
visit '/jenny/last-week'
expect_text 'This Haul is closed', 'a closed Haul says it is closed'
expect_text 'Your Order', 'the closed Haul shows the Customer’s Order'
expect_text 'Melon, Whole × 1', 'with its lines'
check(page.has_no_button?('Create Order') && page.has_no_button?('Update Order'), 'no order button after the Cutoff')
snap 'closed-haul'
nav 'See Jenny’s Gilroy Haul’s open Hauls', heading: 'Jenny’s Gilroy Haul'
check(URI(page.current_url).path == '/jenny', 'the closed Haul links to the Hauler page')
snap 'closed-haul-back-to-hauler'

visit '/jenny/next-week'
expect_text "The page you were looking for doesn't exist", 'a draft Haul link is a 404 for a Customer'
snap 'draft-haul-404'

# A new Owner sets up a Hauler and a Haul, then renames both link names.
sign_in_as owner_phone, name: 'Kim'
nav 'New Hauler', heading: 'New Hauler'
fill_in 'Name', with: hauler_name
fill_in 'Link name', with: link_name
nav 'Create Hauler', heading: hauler_name

nav 'New Haul', heading: 'New Haul'
fill_in 'Name', with: haul_name
fill_in 'Link name', with: 'join'
fill_in 'Close time', with: Time.now + (3 * 24 * 3600)
nav 'Create Haul', text: 'Link name is reserved'
snap 'haul-link-name-reserved'
fill_in 'Link name', with: ''
nav 'Create Haul', heading: haul_name
expect_text "/#{link_name}/saturday-plums", 'a Haul left without a link name gets one from its name'
snap 'haul-created'
nav 'Open for orders', text: 'Haul is open for orders'

nav 'Edit', heading: 'Edit Haul'
fill_in 'Link name', with: 'plums-dec-19'
nav 'Update Haul', heading: haul_name
expect_text "/#{link_name}/plums-dec-19", 'the Haul has its new link name'
snap 'haul-renamed'

nav hauler_name, heading: hauler_name
nav 'Edit', heading: "Edit #{hauler_name}"
fill_in 'Link name', with: new_link_name
choose 'Products with prices' # Bob is only a Visitor here; this lets him see the Haul below
nav 'Save', text: 'Old links keep working'
snap 'hauler-renamed'

# Old links someone already shared keep working.
sign_in_as 'bob'
visit "/#{link_name}"
check(URI(page.current_url).path == "/#{new_link_name}", "old Hauler link redirects (#{page.current_url})")
expect_text haul_name, 'the renamed Hauler page lists the open Haul'
snap 'old-hauler-link'

visit "/#{link_name}/saturday-plums"
check(URI(page.current_url).path == "/#{new_link_name}/plums-dec-19",
      "a link with both old names redirects to the current one (#{page.current_url})")
expect_text haul_name, 'the old Haul link lands on the Haul'
snap 'old-haul-link'

state = db(<<~RUBY)
  h = Hauler.find_by!(link_name: #{new_link_name.dump})
  print({ former: h.former_link_names.pluck(:link_name),
          hauls: h.hauls.map { |haul| [haul.link_name, haul.former_link_names.pluck(:link_name)] } }.to_json)
RUBY
check(state['former'] == [link_name], "database: the Hauler keeps its old link name (#{state['former']})")
check(state['hauls'] == [['plums-dec-19', ['saturday-plums']]], "database: the Haul keeps its old link name (#{state['hauls']})")
