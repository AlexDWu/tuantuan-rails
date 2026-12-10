# frozen_string_literal: true

class ItemsController < ApplicationController
  before_action :authenticate_user!

  def create
    @haul = Haul.find(params.expect(:haul_id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user

    @item = @haul.items.create(item_params)
    redirect_to haul_path(@haul)
  end

  def destroy
    @haul = Haul.find(params.expect(:haul_id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user

    @item = @haul.items.find(params.expect(:id))
    @item.destroy
    redirect_to haul_path(@haul), status: :see_other
  end

  private

  def item_params
    params.expect(item: [:name, :max_quantity, { images: [] }])
  end
end
