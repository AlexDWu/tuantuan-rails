# frozen_string_literal: true

# The Crew's saved Pickup spots: name, address and notes, so Pickups don't
# need the address retyped. Added from the Pickups page.
class PickupSpotsController < ApplicationController
  def edit
    @pickup_spot = PickupSpot.find(params.expect(:id))
    authorize! :manage_pickups?, @pickup_spot.hauler
  end

  def create
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_pickups?, @hauler
    @pickup_spot = @hauler.pickup_spots.build(pickup_spot_params)

    if @pickup_spot.save
      redirect_to hauler_pickups_path(@hauler), notice: "#{@pickup_spot.name} saved."
    else
      @pickup = Pickup.new
      render 'pickups/index', status: :unprocessable_content
    end
  end

  def update
    @pickup_spot = PickupSpot.find(params.expect(:id))
    authorize! :manage_pickups?, @pickup_spot.hauler

    if @pickup_spot.update(pickup_spot_params)
      redirect_to hauler_pickups_path(@pickup_spot.hauler), notice: "#{@pickup_spot.name} saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def pickup_spot_params
    params.expect(pickup_spot: %i[name address notes])
  end
end
