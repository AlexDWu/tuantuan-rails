# frozen_string_literal: true

class OrdersController < ApplicationController
  before_action :authenticate_user!

  def index
    if params[:haul_id]
      # A Hauler viewing the orders for one of their hauls
      @haul = current_user.hauls.find(params.expect(:haul_id))
      @items = @haul.items.order(:id)
      @orders = @haul.orders.includes(:user, :item_orders)
      render :haul_orders
    else
      @orders = current_user.orders.includes(haul: { items: { images_attachments: :blob } })
    end
  end

  def edit
    @order = current_user.orders.find(params.expect(:id))
    @order.build_missing_item_orders
  end

  def create
    @order = current_user.orders.build(create_params)

    if @order.save
      redirect_to edit_order_path(@order), notice: 'Order successfully created'
    else
      @haul = @order.haul
      render 'hash/show', status: :unprocessable_content
    end
  end

  def update
    @order = current_user.orders.find(params.expect(:id))

    if @order.update(update_params)
      redirect_to edit_order_path(@order), notice: 'Order successfully updated'
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def create_params
    params.expect(order: [:haul_id, { item_orders_attributes: [%i[quantity item_id]] }])
  end

  # The haul can't change once an order exists.
  def update_params
    params.expect(order: [{ item_orders_attributes: [%i[id quantity item_id]] }])
  end
end
