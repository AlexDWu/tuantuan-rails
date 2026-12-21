# frozen_string_literal: true

# The Crew changing one Delivery's fee as a one-off, such as waiving it on a
# given night. The Customer's own fee is left as it is (ADR 0004).
class DeliveryFeesController < ApplicationController
  before_action :set_hand_off

  def update
    if @hand_off.update(params.expect(hand_off: [:delivery_fee]))
      redirect_to day, notice: "#{customer_label}’s delivery fee is now #{helpers.money(@hand_off.delivery_fee_cents)}."
    else
      redirect_to day,
                  alert: "#{customer_label}’s delivery fee #{@hand_off.errors.messages_for(:delivery_fee_cents).first}."
    end
  end

  private

  def set_hand_off
    @hand_off = HandOff.deliveries.find(params.expect(:hand_off_id))
    authorize! :manage_deliveries?, @hand_off.hauler
  end

  def day
    hauler_delivery_path(@hand_off.hauler, @hand_off.delivered_on.iso8601)
  end

  def customer_label
    @hand_off.user.name.presence || @hand_off.user.phone
  end
end
