# frozen_string_literal: true

class HaulsController < ApplicationController
  before_action :authenticate_user!

  def index
    @user = current_user
    @hauls = Haul.where(user: @user)
  end

  def show
    @haul = Haul.find(params.expect(:id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user
  end

  def new
    @haul = Haul.new
  end

  def edit
    @haul = Haul.find(params.expect(:id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user
  end

  def create
    @haul = Haul.new(haul_params.merge(user: current_user, status: 'draft'))

    if @haul.save
      redirect_to @haul
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @haul = Haul.find(params.expect(:id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user

    if @haul.update(haul_params)
      redirect_to @haul
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Moves a draft haul to open so Customers can order from it.
  def open
    @haul = current_user.hauls.find(params.expect(:id))
    @haul.open!
    redirect_to @haul, notice: 'Haul is open for orders'
  end

  def destroy
    @haul = Haul.find(params.expect(:id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user

    @haul.destroy
    redirect_to hauls_path, status: :see_other
  end

  private

  def haul_params
    params.expect(haul: %i[name close_time])
  end
end
