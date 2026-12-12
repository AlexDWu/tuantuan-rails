# frozen_string_literal: true

require 'test_helper'

# Capybara 3.40 resets Chrome between tests with
# `Storage.clearDataForOrigin(origin: '*')`, which recent Chrome rejects with
# "* is not a valid URL". Clear cookies through `Storage.clearCookies` instead.
# The app keeps nothing in local storage. Remove this once Capybara ships a fix.
module ChromeStorageResetWorkaround
  def execute_cdp(cmd, **params)
    return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Storage.clearCookies')
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetWorkaround)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include Devise::Test::IntegrationHelpers

  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]
end
