# frozen_string_literal: true

# Runs journey files against a live Tuantuan instance in headless Chrome.
# Called by `verify drive`; it sets BASE_URL, EVIDENCE_DIR and VERIFY_ENV.
# A journey is plain Ruby evaluated with the Capybara DSL plus the helpers below.

require 'capybara/dsl'
require 'selenium-webdriver'
require 'fileutils'
require 'json'
require 'open3'
require 'shellwords'

# Same workaround as test/application_system_test_case.rb: Capybara 3.40 resets Chrome
# with `Storage.clearDataForOrigin(origin: '*')`, which recent Chrome rejects.
module ChromeStorageResetWorkaround
  def execute_cdp(cmd, **params)
    return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Storage.clearCookies')
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetWorkaround)

Capybara.register_driver :verify_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless=new')
  options.add_argument('--window-size=1400,1400')
  Capybara::Selenium::Driver.new(app, browser: :chrome, options:)
end
Capybara.default_driver = :verify_chrome
Capybara.run_server = false
Capybara.app_host = ENV.fetch('BASE_URL')
Capybara.default_max_wait_time = 5

class Journey
  include Capybara::DSL

  attr_reader :failures

  def initialize(path)
    @path = path
    @name = File.basename(path, '.rb')
    @dir = File.join(ENV.fetch('EVIDENCE_DIR'), @name)
    FileUtils.mkdir_p(@dir)
    @step = 0
    @failures = []
  end

  def run
    log "journey #{@name} against #{Capybara.app_host}"
    instance_eval(File.read(@path), @path)
  rescue StandardError => e
    @failures << "#{e.class}: #{e.message.lines.first&.strip}"
    log "ERROR #{e.class}: #{e.message}"
    log e.backtrace.grep(/#{Regexp.escape(@path)}/).first.to_s
    snap 'error'
  ensure
    log(@failures.empty? ? 'RESULT pass' : "RESULT fail (#{@failures.size})")
    # A fresh browser per journey keeps cookies and the lost-input state from leaking across.
    Capybara.current_session.driver.quit
  end

  # --- helpers available inside journeys ---

  # Seed people from test/fixtures/users.yml, by first name.
  SEED_PHONES = { 'jenny' => '+14155550101', 'alice' => '+14155550102', 'bob' => '+14155550103',
                  'lily' => '+14155550120', 'ray' => '+14155550130' }.freeze
  # The fake code sender's fixed code (config.x.sign_in_codes.fixed_code in config/environments/development.rb).
  FIXED_CODE = '123456'

  # Signs in through the real phone sign-in pages, in a fresh session, with the fixed code.
  #
  #   sign_in_as 'jenny'                          # a seed person: jenny, alice or bob
  #   sign_in_as '+14155550199', name: 'Carol'    # someone new; answers the first-time name page
  #
  # Waits for "Signed in as <name>", which only a signed-in person sees.
  def sign_in_as(who, name: nil)
    phone = SEED_PHONES.fetch(who.to_s.downcase, who)
    Capybara.reset_sessions!
    visit '/session/new'
    fill_in 'Phone number', with: phone
    nav 'Text me a code', heading: 'Enter your code'
    fill_in 'Code', with: FIXED_CODE
    if name
      nav 'Sign in', heading: 'Your name'
      fill_in 'Name', with: name
      nav 'Save', text: "Signed in as #{name}"
    else
      nav 'Sign in', text: 'Signed in as'
    end
  end

  # WHY THESE HELPERS EXIST
  # After a few Turbo page swaps, Chrome stops delivering synthetic input to the page: WebDriver
  # clicks and keystrokes, and even raw DevTools Input events, never reach it (no pointerdown or
  # keydown fires), while scripts, Turbo and DOM-dispatched events keep working. It happens in
  # headless Chrome 155 and 159 and headed 159, and never with Turbo blocked. Once it starts it lasts for the
  # rest of that browser, so the driver gives each journey a fresh one. The helpers below try real
  # input first, detect when it was lost, then fall back to DOM events on the same element and log a
  # WARN, so evidence always says which path was used. See features/README.md, Gotchas.
  
  # Clicks a link or button that should change the page, then waits for the destination:
  # an <h1> containing `heading`, or `text` anywhere. Use it for every navigating click or submit.
  # It also waits for Turbo to settle, so the next step never reads the previous page.
  # Pass `scope:` (an element, e.g. find('li.card', text: 'Farm produce')) to pick one of several
  # same-named links; don't wrap nav in `within`, whose element goes stale once the page changes.
  def nav(locator, heading: nil, text: nil, scope: page)
    raise ArgumentError, "nav needs heading: or text:" unless heading || text
  
    target = heading ? "h1 #{heading.inspect}" : text.inspect
    element = scope.find(:link_or_button, locator)
    if @dom_input
      dom_click(element, locator)
    else
      element.click
      return check(true, "#{locator} -> #{target}") if arrived?(heading, text, 3)
  
      input_lost!("click on #{locator.inspect}")
      begin
        dom_click(element, locator)
      rescue Selenium::WebDriver::Error::StaleElementReferenceError
        log "WARN #{locator.inspect} went stale, so the first click did navigate; waiting longer"
      end
    end
    check(arrived?(heading, text, Capybara.default_max_wait_time), "#{locator} -> #{target}") ||
      raise("#{locator.inspect} did not lead to #{target}")
  end
  
  # Types into a field, then checks the value really landed; falls back to setting it via the DOM.
  def fill_in(locator, with:, **options)
    field = find(:fillable_field, locator, **options)
    # A datetime-local input only accepts YYYY-MM-DDTHH:MM; Capybara formats Time the same way.
    value = with.is_a?(Time) ? with.strftime('%Y-%m-%dT%H:%M') : with.to_s
    unless @dom_input
      field.set(with)
      return field if field.value == value

      input_lost!("typing into #{locator.inspect}")
    end
    execute_script(<<~JS, field, value)
      arguments[0].value = arguments[1];
      arguments[0].dispatchEvent(new Event("input", { bubbles: true }));
      arguments[0].dispatchEvent(new Event("change", { bubbles: true }));
    JS
    log "WARN DOM value set on #{locator.inspect}"
    field
  end
  
  # Picks a radio button or checkbox by its label, then checks it took; falls back like fill_in.
  def choose(locator)
    field = find(:radio_button, locator, visible: :all)
    unless @dom_input
      field.click
      return field if field.checked?

      input_lost!("choosing #{locator.inspect}")
    end
    execute_script(<<~JS, field)
      arguments[0].checked = true;
      arguments[0].dispatchEvent(new Event("change", { bubbles: true }));
    JS
    log "WARN DOM choice on #{locator.inspect}"
    field
  end

  # A click that doesn't navigate (e.g. inside accept_confirm). Falls back like nav once input is lost.
  def click_on(locator, **options)
    element = find(:link_or_button, locator, **options)
    @dom_input ? dom_click(element, locator) : element.click
  end
  
  private
  
  def arrived?(heading, text, wait)
    seen = heading ? page.has_css?("h1", text: heading, wait:) : page.has_text?(text, wait:)
    # On a repeat visit Turbo may show a cached preview first; wait for the real page.
    seen && page.has_no_css?("html[aria-busy], html[data-turbo-preview]", wait:) &&
      (heading ? page.has_css?("h1", text: heading) : page.has_text?(text))
  end
  
  def input_lost!(what)
    @dom_input = true
    log "WARN #{what} never reached the page; using DOM events for the rest of this journey"
  end
  
  def dom_click(element, locator)
    execute_script("arguments[0].click()", element)
    log "WARN DOM click on #{locator.inspect}"
  end
  
  public
  
  # Records a screenshot, the page HTML and its visible text, numbered in step order.
  def snap(label)
    @step += 1
    base = File.join(@dir, format('%02d-%s', @step, label.gsub(/[^a-z0-9]+/i, '-')))
    page.save_screenshot("#{base}.png")
    File.write("#{base}.html", page.html)
    File.write("#{base}.txt", "#{page.current_url}\n\n#{page.text}")
    log "snap #{File.basename(base)} (#{page.current_url})"
  end

  def check(ok, what)
    log "#{ok ? 'PASS' : 'FAIL'} #{what}"
    @failures << what unless ok
    ok
  end

  def expect_text(text, what = "page shows #{text.inspect}")
    check(page.has_text?(text), what)
  end

  def expect_no_text(text, what = "page does not show #{text.inspect}")
    check(page.has_no_text?(text), what)
  end

  # Evaluates Ruby against this run's database (side-effect proof). Returns parsed JSON.
  # The snippet must print JSON, e.g. db("print Order.count.to_json").
  def db(ruby)
    out, err, status = Open3.capture3("#{ENV.fetch('VERIFY_ENV')} bin/rails runner #{Shellwords.escape(ruby)}")
    raise "db failed: #{err.lines.last}" unless status.success?

    log "db #{ruby} => #{out.strip}"
    JSON.parse(out)
  end

  def log(msg)
    line = "[#{Time.now.strftime('%H:%M:%S')}] #{msg}"
    puts line
    File.write(File.join(@dir, 'steps.log'), "#{line}\n", mode: 'a')
  end
end

failed = ARGV.map { |path| Journey.new(File.expand_path(path)).tap(&:run) }.reject { |j| j.failures.empty? }
Capybara.current_session.driver.quit
exit(failed.empty? ? 0 : 1)
