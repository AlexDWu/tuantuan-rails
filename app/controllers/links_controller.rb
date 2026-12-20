# frozen_string_literal: true

# Readable links (ADR 0002): a Hauler's page at /<hauler> and each Haul at
# /<hauler>/<haul>. Former link names redirect to current ones, and so do old
# /<sqid> short links. Redirects are temporary (302) because a name can be
# renamed back, and a cached permanent redirect would then loop.
#
# Anyone can open these links. Customers and Crew get the order form;
# Visitors see what the Hauler's Visitor setting allows (Policy).
class LinksController < ApplicationController
  allow_signed_out_access
  before_action :come_back_after_sign_in, unless: :authenticated?

  def hauler
    @hauler = Hauler.for_link_name(params[:hauler_link_name])
    return redirect_to haul_link_path(haul_from_sqid) if @hauler.nil?
    return redirect_to hauler_link_path(@hauler) if @hauler.link_name != params[:hauler_link_name]

    @hauls = @hauler.hauls.accepting_orders.order(:close_time) if allowed_to?(:see_products?, @hauler)
  end

  def haul
    hauler = Hauler.for_link_name!(params[:hauler_link_name])
    @haul = hauler.hauls.for_link_name!(params[:haul_link_name])
    return redirect_to haul_link_path(@haul) if renamed?(hauler, @haul)

    authorize! :view_haul?, @haul
    load_order if allowed_to?(:order_from?, hauler)
  end

  private

  # Only Customers and Crew get an Order; the page shows Visitors none.
  def load_order
    @order = current_user.orders.find_or_initialize_by(haul: @haul)
    @order.build_missing_order_lines if @haul.accepting_orders?
  end

  # A Customer who taps a link while signed out signs in from here and lands
  # back on the same page.
  def come_back_after_sign_in
    session[:return_to_after_authenticating] = request.url
  end

  def renamed?(hauler, haul)
    hauler.link_name != params[:hauler_link_name] || haul.link_name != params[:haul_link_name]
  end

  # Hauls used to be shared as /<sqid>.
  def haul_from_sqid
    sqid = params[:hauler_link_name]
    Haul.from_sqid(sqid).tap { |haul| raise ActiveRecord::RecordNotFound unless haul.sqid == sqid }
  end
end
