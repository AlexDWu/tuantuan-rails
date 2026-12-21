# frozen_string_literal: true

# The Crew changing a Customer's Order: part Sizes, a custom price for a line,
# a custom line with no Size, a note, and the Pickup or Delivery. Works before and after the Cutoff
# (ADR 0003). Customers change their own Orders through OrdersController.
class CrewOrdersController < ApplicationController
  before_action :set_order

  def edit
    @order.build_missing_order_lines
  end

  def update
    @order.assign_attributes(order_params)

    if @order.save_as_crew
      redirect_to edit_haul_crew_order_path(@haul, @order), notice: "#{@order.user.display_name}’s order updated"
    else
      @order.build_missing_order_lines
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_order
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :edit_orders?, @haul.hauler
    @order = @haul.orders.find(params.expect(:id))
  end

  def order_params
    params.expect(order: [:note, :hand_off_method, :delivery_address,
                          { order_lines_attributes: [%i[id quantity size_id product_id unit_price note]] }])
  end
end
