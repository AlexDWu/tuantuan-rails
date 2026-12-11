# frozen_string_literal: true

class OrdersController < ApplicationController
  before_action :authenticate_user!

  def index
    @user = current_user

    if params[:haul_id]
      # A Hauler viewing the orders for one of their hauls
      @haul = Haul.find_by(id: params[:haul_id], user: current_user)
      @items = @haul.items.order(id: :asc)
      @orders = @haul.orders.includes(:item_orders)
      render('haul_orders')
    else
      @orders = Order.where(user: @user).includes(haul: { items: { images_attachments: :blob } })
    end
  end

  def edit
    @order = Order.find(params.expect(:id))
    raise ActionController::RoutingError, 'Not Found' if @order.user != current_user
  end

  def create
    @order = Order.create!(order_params.merge(user: current_user))
    flash[:notice] = 'Order Sucessfully Created'
    redirect_to edit_order_path @order
  end

  def update
    @order = current_user.orders.find(params.expect(:id))
    @order.update!(order_params)
    flash[:notice] = 'Order Sucessfully Updated'
    redirect_to edit_order_path @order
  end

  private

  def order_params
    params.expect(order: [:haul_id, { item_orders_attributes: [%i[id quantity item_id]] }])
  end
end
