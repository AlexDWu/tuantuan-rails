# frozen_string_literal: true

# A Hauler's Join Link, /<hauler>/join/<token> (ADR 0006). Whoever opens it
# and signs in becomes an active Customer straight away, with no approval step:
# the Hauler shares it only inside a community they already control.
class JoinsController < ApplicationController
  allow_signed_out_access
  before_action :set_hauler

  def show
    return render :expired, status: :not_found unless current_join_token?
    return redirect_to join_link_path(@hauler) if @hauler.link_name != params[:hauler_link_name]
    return request_authentication unless authenticated?
    return render :removed, status: :forbidden unless allowed_to?(:join?, @hauler)

    join
  end

  private

  def set_hauler
    @hauler = Hauler.for_link_name!(params[:hauler_link_name])
  end

  def join
    CustomerMembership.join(hauler: @hauler, user: current_user)
    redirect_to hauler_link_path(@hauler), notice: "You’re a Customer of #{@hauler.name}. Welcome!"
  end

  # A reset Join Link stops working (ADR 0006).
  def current_join_token?
    ActiveSupport::SecurityUtils.secure_compare(@hauler.join_token, params[:token].to_s)
  end
end
