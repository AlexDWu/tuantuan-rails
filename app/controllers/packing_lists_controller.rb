# frozen_string_literal: true

# A printable packing list for a Pickup: one slip per Customer collecting
# there, with every line of their Orders across Hauls.
class PackingListsController < ApplicationController
  def show
    @pickup = Pickup.find(params.expect(:pickup_id))
    authorize! :manage_pickups?, @pickup.hauler
    @hand_offs = @pickup.hand_offs_for_packing
    render layout: 'print'
  end
end
