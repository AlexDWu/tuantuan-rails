# frozen_string_literal: true

require 'test_helper'

module SignInCodes
  # The Twilio adapter is tested against a recording stand-in for HTTP, so no
  # test reaches the network. The app itself never uses it outside production.
  class TwilioVerifySenderTest < ActiveSupport::TestCase
    # Records each post and answers with the next canned [status, body].
    class RecordingHttp
      attr_reader :posts

      def initialize(*responses)
        @responses = responses
        @posts = []
      end

      def post(uri, form)
        @posts << [uri.to_s, form]
        @responses.shift
      end
    end

    test 'tests and development use the fake sender, never Twilio' do
      assert_instance_of FakeSender, SignInCodes.sender
    end

    test 'requesting a code starts an SMS verification' do
      http = RecordingHttp.new([201, { 'status' => 'pending' }])

      sender(http).send_code('+14155550101')

      assert_equal [['https://verify.twilio.com/v2/Services/VA123/Verifications',
                     { 'To' => '+14155550101', 'Channel' => 'sms' }]], http.posts
    end

    test 'a code is right only when Twilio approves it' do
      http = RecordingHttp.new([200, { 'status' => 'approved' }], [200, { 'status' => 'pending' }],
                               [404, {}])

      assert sender(http).correct_code?('+14155550101', ' 123456 ')
      assert_not sender(http).correct_code?('+14155550101', '000000')
      assert_not sender(http).correct_code?('+14155550101', '123456')
      assert_equal ['https://verify.twilio.com/v2/Services/VA123/VerificationCheck',
                    { 'To' => '+14155550101', 'Code' => '123456' }], http.posts.first
    end

    test 'a failed send is reported' do
      assert_raises(SendFailed) { sender(RecordingHttp.new([429, {}])).send_code('+14155550101') }
    end

    private

    def sender(http)
      TwilioVerifySender.new(account_sid: 'AC123', auth_token: 'secret', service_sid: 'VA123', http:)
    end
  end
end
