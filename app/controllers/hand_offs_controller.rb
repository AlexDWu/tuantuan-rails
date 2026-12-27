# frozen_string_literal: true

# Saturday night for the Crew: mark Hand-offs handed over, and list every
# Hand-off still owing money, from any week (ADR 0007).
class HandOffsController < ApplicationController
  def unpaid
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_hand_offs?, @hauler
    hand_offs = @hauler.hand_offs.includes(:user, :payments, pickup: :pickup_spot, orders: :order_lines).oldest_first
    @owing = hand_offs.select { it.balance_cents.positive? }
    @credit = hand_offs.select { it.balance_cents.negative? }
  end

  def hand_over
    hand_off = HandOff.find(params.expect(:id))
    authorize! :manage_hand_offs?, hand_off.hauler
    hand_off.hand_over!
    redirect_back_or_to helpers.crew_hand_off_list_path(hand_off),
                        status: :see_other, notice: "#{hand_off.user.display_name} handed over."
  end

  def undo_hand_over
    hand_off = HandOff.find(params.expect(:id))
    authorize! :manage_hand_offs?, hand_off.hauler
    hand_off.undo_hand_over!
    redirect_back_or_to helpers.crew_hand_off_list_path(hand_off),
                        status: :see_other, notice: "#{hand_off.user.display_name} not handed over yet."
  end
end
