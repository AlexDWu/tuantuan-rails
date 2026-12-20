# frozen_string_literal: true

# A Hauler's Crew. Everyone on it can see who else is; only the Owner adds or
# removes people (ADR 0005).
class CrewMembershipsController < ApplicationController
  before_action :set_hauler

  def index
    authorize! :see_crew?, @hauler
    load_crew
    @phone = ''
  end

  def create
    authorize! :manage_crew?, @hauler
    membership = CrewMembership.add(hauler: @hauler, phone: params[:phone])

    if membership.persisted?
      redirect_to hauler_crew_memberships_path(@hauler), notice: "#{crew_label(membership.user)} is on the Crew."
    else
      load_crew
      @phone = params[:phone]
      @errors = membership.errors.full_messages
      render :index, status: :unprocessable_content
    end
  end

  def destroy
    authorize! :manage_crew?, @hauler
    membership = @hauler.crew_memberships.crew.find(params.expect(:id))
    membership.destroy!
    redirect_to hauler_crew_memberships_path(@hauler), status: :see_other,
                                                       notice: "#{crew_label(membership.user)} is off the Crew."
  end

  private

  def set_hauler
    @hauler = Hauler.find(params.expect(:hauler_id))
  end

  # The Owner first, then Crew in the order they were added.
  def load_crew
    @memberships = @hauler.crew_memberships.includes(:user).order(:created_at).partition(&:owner?).flatten
  end

  def crew_label(user)
    user.name.presence || user.phone
  end
end
