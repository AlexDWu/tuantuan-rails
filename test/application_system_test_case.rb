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
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]

  # Signs `user` in through the real phone sign-in pages with the fake sender's
  # fixed code, starting from a fresh browser session. Call it again to switch
  # to someone else:
  #
  #   sign_in_as users(:jenny)
  #   visit haulers_path
  def sign_in_as(user)
    Capybara.reset_session!
    visit new_session_path
    fill_in 'Phone number', with: user.phone
    click_on 'Text me a code'
    fill_in 'Code', with: Rails.configuration.x.sign_in_codes.fixed_code
    click_on 'Sign in'
    assert_text "Signed in as #{user.name}"
  end
end
