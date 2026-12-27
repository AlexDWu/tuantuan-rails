# frozen_string_literal: true

require 'test_helper'

# The suggested split for a Shortfall (ADR 0003): oldest Order first, in
# Product units. The Crew can change any of it.
class ShortfallSuggestionTest < ActiveSupport::TestCase
  test 'fills Orders oldest first until the amount received runs out' do
    assert_equal [2, 1.5, 0], Shortfall::Suggestion.split(received: 3.5, wanted: [2, 3, 1])
  end

  test 'gives everyone what they ordered when there is enough' do
    assert_equal [1, 0.5], Shortfall::Suggestion.split(received: 10, wanted: [1, 0.5])
  end

  test 'gives nothing when nothing was received' do
    assert_equal [0, 0], Shortfall::Suggestion.split(received: 0, wanted: [1, 2])
  end
end
