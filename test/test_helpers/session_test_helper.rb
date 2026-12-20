# frozen_string_literal: true

# Signs people in and out in request (integration) tests without going through
# the SMS code pages. Use it whenever a test is about something other than
# signing in:
#
#   sign_in_as users(:jenny)
#   get haulers_path
#
# It creates a real Session for the user and sets the same signed cookie that
# signing in sets, so the app sees an ordinary signed-in browser. To test the
# sign-in pages themselves, see test/integration/sign_in_test.rb. System tests
# sign in through the real pages instead (see ApplicationSystemTestCase).
module SessionTestHelper
  def sign_in_as(user)
    Current.session = user.sessions.create!
    ActionDispatch::TestRequest.create.cookie_jar.tap do |cookie_jar|
      cookie_jar.signed[:session_id] = Current.session.id
      cookies['session_id'] = cookie_jar[:session_id]
    end
  end

  def sign_out
    Current.session&.destroy!
    cookies.delete('session_id')
  end
end
