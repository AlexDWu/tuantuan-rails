# frozen_string_literal: true

require 'test_helper'

# Signing in with a phone number and a one-time code (ADR 0001).
# In tests the code sender is the fake, which accepts only the fixed code.
class SignInTest < ActionDispatch::IntegrationTest
  test 'a signed-out visit is sent to sign in, then back where it started' do
    get haulers_path

    assert_redirected_to new_session_path

    post sign_in_code_path, params: { phone: '(415) 555-0101' }

    assert_redirected_to sign_in_code_path
    follow_redirect!

    assert_select 'p', text: /\+14155550101/

    post session_path, params: { code: fixed_code }

    assert_redirected_to haulers_url
    follow_redirect!

    assert_select 'p', text: /Signed in as Jenny/
  end

  test 'a wrong code is refused' do
    post sign_in_code_path, params: { phone: '+1 415 555 0101' }
    post session_path, params: { code: '000000' }

    assert_response :unprocessable_content
    assert_select 'p', text: /didn.t work/

    get haulers_path

    assert_redirected_to new_session_path
  end

  test 'a phone number that is not a phone number is refused' do
    post sign_in_code_path, params: { phone: 'call me' }

    assert_response :unprocessable_content
    assert_select 'p', text: /valid phone number/
  end

  test 'entering a code without asking for one starts over' do
    post session_path, params: { code: fixed_code }

    assert_redirected_to new_session_path
  end

  test 'first sign-in asks for a display name, then carries on' do
    get orders_path
    post sign_in_code_path, params: { phone: '415-555-0199' }

    assert_difference -> { User.count } do
      post session_path, params: { code: fixed_code }
    end

    assert_redirected_to edit_profile_path

    # Every page asks for the name until it's given.
    get haulers_path

    assert_redirected_to edit_profile_path

    patch profile_path, params: { user: { name: '' } }

    assert_response :unprocessable_content

    patch profile_path, params: { user: { name: 'Carol' } }

    assert_redirected_to orders_url
    assert_equal 'Carol', User.find_by!(phone: '+14155550199').name
  end

  test 'signing in again with the same number is the same person' do
    post sign_in_code_path, params: { phone: '4155550102' }

    assert_no_difference -> { User.count } do
      post session_path, params: { code: fixed_code }
    end
    follow_redirect!

    assert_select 'p', text: /Signed in as Alice/
  end

  test 'the session cookie lasts a long time' do
    post sign_in_code_path, params: { phone: '4155550101' }
    post session_path, params: { code: fixed_code }

    assert_match(/expires=/i, response.headers['set-cookie'].to_s)
  end

  test 'signing out ends the session' do
    sign_in_as users(:jenny)
    delete session_path

    assert_redirected_to new_session_path

    get haulers_path

    assert_redirected_to new_session_path
  end

  test 'code requests are limited per phone number' do
    SignInCodesController::PER_PHONE_LIMIT.times do
      post sign_in_code_path, params: { phone: '4155550101' }

      assert_redirected_to sign_in_code_path
    end

    post sign_in_code_path, params: { phone: '+1 (415) 555-0101' }

    assert_response :too_many_requests
    assert_select 'p', text: /Too many codes/

    # Another number from the same place is still fine.
    post sign_in_code_path, params: { phone: '4155550102' }

    assert_redirected_to sign_in_code_path
  end

  test 'code requests are limited per IP address' do
    SignInCodesController::PER_IP_LIMIT.times do |i|
      post sign_in_code_path, params: { phone: format('41555502%02d', i) }
    end

    post sign_in_code_path, params: { phone: '4155550300' }

    assert_response :too_many_requests
  end

  private

  def fixed_code
    Rails.configuration.x.sign_in_codes.fixed_code
  end
end
