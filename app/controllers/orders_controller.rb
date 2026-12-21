# frozen_string_literal: true

class OrdersController < ApplicationController
  def index
    return haul_orders if params[:haul_id]

    # Orders going to the same Pickup, or delivered on the same day, are one
    # Hand-off with one total. Orders from before Hauls offered Pickups have
    # no Hand-off. Newest first.
    @hand_offs = current_user.hand_offs.newest_first
                             .includes(:hauler, :payments, pickup: :pickup_spot, orders: %i[order_lines haul])
    @other_orders = current_user.orders.where(hand_off: nil).includes(:order_lines, :haul)
  end

  def edit
    @order = current_user.orders.find(params.expect(:id))
    authorize! :order_from?, @order.haul.hauler
    @order.build_missing_order_lines
  end

  def create
    authorize! :order_from?, Haul.find(create_params[:haul_id]).hauler
    @order = current_user.orders.build(create_params)

    if @order.save_as_customer
      redirect_to edit_order_path(@order), notice: 'Order successfully created'
    else
      @haul = @order.haul
      @order.build_missing_order_lines if @haul
      render 'links/haul', status: :unprocessable_content
    end
  end

  def update
    @order = current_user.orders.find(params.expect(:id))
    authorize! :order_from?, @order.haul.hauler
    @order.assign_attributes(update_params)

    if @order.save_as_customer
      redirect_to edit_order_path(@order), notice: 'Order successfully updated'
    else
      @order.build_missing_order_lines
      render :edit, status: :unprocessable_content
    end
  end

  private

  # The Crew viewing the orders for one of their Hauler's hauls
  def haul_orders
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :manage_hauls?, @haul.hauler
    @sizes = Size.joins(:product).where(products: { haul_id: @haul.id }).includes(:product).order(:product_id, :id)
    @orders = @haul.orders.includes(:user, order_lines: :product)
    render :haul_orders
  end

  def create_params
    params.expect(order: [:haul_id, :hand_off_method, :delivery_address,
                          { order_lines_attributes: [%i[quantity size_id]] }])
  end

  # The haul can't change once an order exists.
  def update_params
    params.expect(order: [:hand_off_method, :delivery_address, { order_lines_attributes: [%i[id quantity size_id]] }])
  end
end
