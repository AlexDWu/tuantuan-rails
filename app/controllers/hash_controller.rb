# frozen_string_literal: true

# The shared order link: /:hash_id
class HashController < ApplicationController
  before_action :authenticate_user!

  def show
    @haul = Haul.from_sqid(params[:hash_id])
    @order = current_user.orders.find_or_initialize_by(haul: @haul)
    @order.build_missing_item_orders
  end
end
