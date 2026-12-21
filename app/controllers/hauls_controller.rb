# frozen_string_literal: true

# The Crew's pages for setting up a Haul. Hauls are made under a Hauler
# (/haulers/:hauler_id/hauls/new); everything else is at /hauls/:id.
class HaulsController < ApplicationController
  before_action :set_hauler, only: %i[new create]
  before_action :set_haul, except: %i[new create]

  def show; end

  # `copy_from` picks the Haul to copy, as the "Copy this Haul" link does.
  def new
    @haul = @hauler.hauls.build(copied_from: source_haul(params[:copy_from]))
  end

  def edit; end

  def create
    source = source_haul(params.dig(:haul, :copied_from_id))
    @haul = source ? source.copy(**haul_params) : @hauler.hauls.build(haul_params.merge(status: 'draft'))
    @haul.pickups = offered_pickups if offered_pickups

    if @haul.save
      redirect_to @haul
    else
      render :new, status: :unprocessable_content
    end
  end

  # Choosing Pickups writes straight away on a saved Haul, so a failed save
  # rolls it back with the rest.
  def update
    saved = Haul.transaction do
      @haul.pickups = offered_pickups if offered_pickups
      @haul.update(haul_params) || raise(ActiveRecord::Rollback)
    end

    if saved
      redirect_to @haul
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Moves a draft haul to open so Customers can order from it.
  def open
    @haul.open!
    redirect_to @haul, notice: 'Haul is open for orders'
  end

  def destroy
    @haul.destroy
    redirect_to hauler_path(@haul.hauler), status: :see_other
  end

  private

  def set_hauler
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_hauls?, @hauler
  end

  def set_haul
    @haul = Haul.find(params.expect(:id))
    authorize! :manage_hauls?, @haul.hauler
  end

  # One of this Hauler's Hauls, or nil to start from scratch. Someone else's
  # Haul is a 404, like any Haul the person can't see.
  def source_haul(id)
    @hauler.hauls.find(id) if id.present?
  end

  def haul_params
    params.expect(haul: [:name, :link_name, :cutoff, :delivery_on, { pickup_ids: [] }]).except(:pickup_ids)
  end

  # The Pickups ticked on the form, from this Hauler's own; nil when the form
  # didn't send the list.
  def offered_pickups
    ids = params.dig(:haul, :pickup_ids)
    (@hauler || @haul.hauler).pickups.where(id: Array(ids).compact_blank) if ids.is_a?(Array)
  end
end
