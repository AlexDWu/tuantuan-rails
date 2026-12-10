# frozen_string_literal: true

class HashController < ApplicationController
  before_action :authenticate_user!
  def show
    @haul = Haul.from_sqid(params[:hash_id])
    @order = Order.find_by(user: current_user, haul: @haul)
    return if @order

    @order = Order.build(user: current_user, haul: @haul, item_orders: @haul.items.map do |item|
      ItemOrder.build(item_id: item.id, quantity: 0)
    end)
  end
end
