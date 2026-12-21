# frozen_string_literal: true

# Saturday night for the Crew: mark Hand-offs handed over, and list every
# Hand-off still owing money, from any week (ADR 0007).
class HandOffsController < ApplicationController
  def index
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_hand_offs?, @hauler
    hand_offs = @hauler.hand_offs.joins(:pickup).order('pickups.starts_at', :id)
                       .includes(:user, :payments, pickup: :pickup_spot, orders: :order_lines)
    @owing = hand_offs.select { it.balance_cents.positive? }
    @credit = hand_offs.select { it.balance_cents.negative? }
  end

  def hand_over
    hand_off = HandOff.find(params.expect(:id))
    authorize! :manage_hand_offs?, hand_off.hauler
    hand_off.hand_over!
    redirect_back_or_to pickup_path(hand_off.pickup), status: :see_other,
                                                      notice: "#{customer_label(hand_off)} handed over."
  end

  private

  def customer_label(hand_off)
    hand_off.user.name.presence || hand_off.user.phone
  end
end
