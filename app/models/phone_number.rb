# frozen_string_literal: true

# Turns what a person types into an E.164 number (+14155550101).
# A number without a country code is taken as US/Canada (+1). Anything
# starting with + keeps its country code.
module PhoneNumber
  E164 = /\A\+[1-9]\d{7,14}\z/

  # Returns the E.164 string, or nil if the input isn't a phone number.
  def self.normalize(input)
    text = input.to_s.strip
    return unless text.match?(/\A\+?[\d\s().-]+\z/)

    digits = text.delete('^0-9')
    digits = with_north_american_country_code(digits) unless text.start_with?('+')
    candidate = "+#{digits}" if digits
    candidate if candidate&.match?(E164)
  end

  # 4155550101 and 14155550101 are both +1 415 555 0101; anything else without
  # a + is ambiguous.
  def self.with_north_american_country_code(digits)
    return "1#{digits}" if digits.length == 10

    digits if digits.length == 11 && digits.start_with?('1')
  end
  private_class_method :with_north_american_country_code
end
