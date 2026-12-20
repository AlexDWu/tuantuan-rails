# frozen_string_literal: true

class Shortfall
  # Tuantuan's suggested split of a Shortfall (ADR 0003): the oldest Order
  # first, each getting what it wanted until the amount received runs out.
  # Everything is in Product units. It only suggests; the Crew decide.
  module Suggestion
    # `wanted` is how much each Order line wanted, in placement order.
    # Returns how much each one gets, in the same order.
    #
    #   Suggestion.split(received: 3.5, wanted: [2, 3, 1]) # => [2, 1.5, 0]
    def self.split(received:, wanted:)
      left = received
      wanted.map do |amount|
        given = amount.clamp(0, [left, 0].max)
        left -= given
        given
      end
    end
  end
end
