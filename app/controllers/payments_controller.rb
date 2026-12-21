# frozen_string_literal: true

# "Mark paid": the Crew record a Payment for a Hand-off's current balance
# (ADR 0007). Tuantuan never handles the money.
class PaymentsController < ApplicationController
  def create
    hand_off = HandOff.find(params.expect(:hand_off_id))
    authorize! :manage_hand_offs?, hand_off.hauler

    redirect_back_or_to helpers.crew_hand_off_list_path(hand_off), status: :see_other, notice: mark_paid(hand_off)
  end

  private

  # Records the Payment and says what was paid. Nothing is recorded when
  # nothing is owed, as when the button is tapped twice.
  def mark_paid(hand_off)
    label = hand_off.user.name.presence || hand_off.user.phone
    return "#{label} doesn’t owe anything." unless hand_off.balance_cents.positive?

    payment = hand_off.mark_paid!(method_note: params.dig(:payment, :method_note))
    "#{label} paid #{helpers.money(payment.amount_cents)}."
  end
end
