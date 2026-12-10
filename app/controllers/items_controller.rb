# frozen_string_literal: true

class ItemsController < ApplicationController
  before_action :authenticate_user!

  def create
    @run = Run.find(params.expect(:run_id))
    raise ActionController::RoutingError, 'Not Found' if @run.user != current_user

    @item = @run.items.create(item_params)
    redirect_to run_path(@run)
  end

  def destroy
    @run = Run.find(params.expect(:run_id))
    raise ActionController::RoutingError, 'Not Found' if @run.user != current_user

    @item = @run.items.find(params.expect(:id))
    @item.destroy
    redirect_to run_path(@run), status: :see_other
  end

  private

  def item_params
    params.expect(item: [:name, :max_quantity, { images: [] }])
  end
end
