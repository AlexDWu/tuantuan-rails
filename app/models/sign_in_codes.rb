# frozen_string_literal: true

# Sends and checks one-time sign-in codes (ADR 0001).
#
# Every sender has the same two methods, both taking an E.164 phone number:
#
#   SignInCodes.sender.send_code(phone)             # text a code; raises SendFailed if it can't
#   SignInCodes.sender.correct_code?(phone, code)   # true if `code` is the one we texted
#
# Which sender runs is set per environment in config.x.sign_in_codes:
#
#   sender: :fake            development and test. Sends nothing and accepts
#                            only `fixed_code` (123456), so people and agents can
#                            sign in without a phone.
#   sender: :twilio_verify   production. Twilio Verify, with credentials from
#                            Rails credentials under `twilio:`.
module SignInCodes
  # The code couldn't be sent, e.g. the provider refused the number.
  class SendFailed < StandardError; end

  def self.sender
    config = Rails.configuration.x.sign_in_codes
    case config.sender
    when :fake then FakeSender.new(fixed_code: config.fixed_code)
    when :twilio_verify then TwilioVerifySender.from_credentials
    else raise ArgumentError, "unknown sign-in code sender #{config.sender.inspect}"
    end
  end
end
