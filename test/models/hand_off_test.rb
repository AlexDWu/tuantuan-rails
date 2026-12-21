# frozen_string_literal: true

require 'test_helper'

class HandOffTest < ActiveSupport::TestCase
  test 'two taps of Mark paid that both saw the balance record one Payment' do
    first_tap = HandOff.find(hand_offs(:alice_saturday).id)
    second_tap = HandOff.find(hand_offs(:alice_saturday).id)
    assert_equal 1250, first_tap.balance_cents
    assert_equal 1250, second_tap.balance_cents

    first_tap.mark_paid!
    second_tap.mark_paid!

    assert_equal [1250], hand_offs(:alice_saturday).payments.reload.map(&:amount_cents)
  end
end
