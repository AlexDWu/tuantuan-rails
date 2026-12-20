# frozen_string_literal: true

require 'net/http'

module SignInCodes
  # Production sender, backed by Twilio Verify (https://www.twilio.com/docs/verify/api).
  # Credentials come from Rails credentials:
  #
  #   twilio:
  #     account_sid: AC...
  #     auth_token: ...
  #     verify_service_sid: VA...
  #
  # `http` is anything with `post(uri, form)` returning [status, parsed JSON body];
  # it defaults to a real HTTPS client and is swapped out in tests.
  class TwilioVerifySender
    BASE_URL = 'https://verify.twilio.com/v2/Services'

    def self.from_credentials
      twilio = Rails.application.credentials.twilio || {}
      new(account_sid: twilio.fetch(:account_sid), auth_token: twilio.fetch(:auth_token),
          service_sid: twilio.fetch(:verify_service_sid))
    end

    def initialize(account_sid:, auth_token:, service_sid:, http: nil)
      @service_sid = service_sid
      @http = http || HttpClient.new(account_sid, auth_token)
    end

    def send_code(phone)
      status, body = @http.post(uri('Verifications'), 'To' => phone, 'Channel' => 'sms')
      raise SendFailed, "Twilio Verify answered #{status}: #{body['message']}" unless success?(status)
    end

    def correct_code?(phone, code)
      status, body = @http.post(uri('VerificationCheck'), 'To' => phone, 'Code' => code.to_s.strip)
      success?(status) && body['status'] == 'approved'
    end

    private

    def uri(path)
      URI("#{BASE_URL}/#{@service_sid}/#{path}")
    end

    def success?(status)
      status.between?(200, 299)
    end

    # Posts a form with basic auth and returns [status, parsed JSON body].
    # Network failures come back as status 0.
    class HttpClient
      NETWORK_ERRORS = [Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError,
                        OpenSSL::SSL::SSLError].freeze

      def initialize(account_sid, auth_token)
        @account_sid = account_sid
        @auth_token = auth_token
      end

      def post(uri, form)
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
          http.request(build_request(uri, form))
        end
        [response.code.to_i, parse(response.body)]
      rescue *NETWORK_ERRORS => e
        Rails.logger.error("[SignInCodes::TwilioVerifySender] #{e.class}: #{e.message}")
        [0, {}]
      end

      private

      def build_request(uri, form)
        Net::HTTP::Post.new(uri).tap do |request|
          request.basic_auth(@account_sid, @auth_token)
          request.set_form_data(form)
        end
      end

      def parse(body)
        JSON.parse(body.presence || '{}')
      rescue JSON::ParserError
        {}
      end
    end
  end
end
