# frozen_string_literal: true

# The Crew's Pickups: a Pickup spot at a start time. The index lists upcoming
# Pickups and the saved spots; a Pickup's page lists every Customer
# collecting there, with all their Orders across Hauls.
class PickupsController < ApplicationController
  def index
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_pickups?, @hauler
    @pickup = Pickup.new
    @pickup_spot = PickupSpot.new
  end

  def show
    @pickup = Pickup.find(params.expect(:id))
    authorize! :manage_pickups?, @pickup.hauler
    @hand_offs = @pickup.hand_offs_for_packing
    @new_customer_ids = @pickup.hauler.customer_memberships.new_customers.pluck(:user_id).to_set
  end

  def create
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_pickups?, @hauler
    @pickup = Pickup.new(starts_at: pickup_params[:starts_at],
                         pickup_spot: @hauler.pickup_spots.find_by(id: pickup_params[:pickup_spot_id]))

    if @pickup.save
      redirect_to hauler_pickups_path(@hauler), notice: "Pickup at #{@pickup} added."
    else
      @pickup_spot = PickupSpot.new
      render :index, status: :unprocessable_content
    end
  end

  private

  def pickup_params
    params.expect(pickup: %i[pickup_spot_id starts_at])
  end
end
