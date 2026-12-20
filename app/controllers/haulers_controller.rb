# frozen_string_literal: true

# Haulers the signed-in person runs, starting a new one, and the Owner
# renaming it.
class HaulersController < ApplicationController
  def index
    @haulers = current_user.haulers.order(:name)
  end

  def show
    @hauler = Hauler.find(params.expect(:id))
    authorize! :manage_hauls?, @hauler
    @hauls = @hauler.hauls.order(close_time: :desc)
  end

  def new
    @hauler = Hauler.new
  end

  def edit
    @hauler = Hauler.find(params.expect(:id))
    authorize! :edit_hauler?, @hauler
  end

  def create
    @hauler = Hauler.start(owner: current_user, **hauler_params)

    if @hauler.save
      redirect_to @hauler, notice: 'Hauler created. You’re its Owner.'
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @hauler = Hauler.find(params.expect(:id))
    authorize! :edit_hauler?, @hauler

    if @hauler.update(hauler_params)
      redirect_to @hauler, notice: 'Hauler saved. Old links keep working.'
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def hauler_params
    params.expect(hauler: %i[name link_name]).to_h.symbolize_keys
  end
end
