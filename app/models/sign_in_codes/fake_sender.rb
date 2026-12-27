# frozen_string_literal: true

module SignInCodes
  # Development and test sender: texts nothing, accepts one fixed code for any number.
  class FakeSender
    def initialize(fixed_code:)
      raise ArgumentError, 'the fake sign-in code sender needs a fixed_code' if fixed_code.blank?
      raise 'the fake sign-in code sender must never run in production' if Rails.env.production?

      @fixed_code = fixed_code.to_s
    end

    def send_code(phone)
      Rails.logger.info("[SignInCodes::FakeSender] code for #{phone} is #{@fixed_code} (nothing sent)")
    end

    def correct_code?(_phone, code)
      ActiveSupport::SecurityUtils.secure_compare(code.to_s.strip, @fixed_code)
    end
  end
end
