# frozen_string_literal: true

require 'test_helper'

class HaulTest < ActiveSupport::TestCase
  test 'round-trips through its sqid' do
    haul = hauls(:produce)

    assert_equal haul, Haul.from_sqid(haul.sqid)
  end

  test 'requires a name and close time' do
    haul = Haul.new(hauler: haulers(:jenny))

    assert_not haul.valid?
    assert_includes haul.errors.attribute_names, :name
    assert_includes haul.errors.attribute_names, :close_time
  end
end
