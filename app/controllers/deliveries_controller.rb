# frozen_string_literal: true

# The Crew's Deliveries (ADR 0004). The index lists upcoming Delivery days; a
# day's page lists every Delivery that day, with the address, the Orders in
# it and its fee, which the Crew can change as a one-off, to plan the drive.
class DeliveriesController < ApplicationController
  before_action :set_hauler

  def index
    today = Date.current
    @counts = @hauler.hand_offs.deliveries.where(delivered_on: today..).group(:delivered_on).count
    offered = @hauler.hauls.where(delivery_on: today..).distinct.pluck(:delivery_on)
    @days = (@counts.keys + offered).uniq.sort
  end

  def show
    @date = Date.iso8601(params.expect(:date))
    @hand_offs = @hauler.hand_offs.where(delivered_on: @date).joins(:user).order('users.name', :id)
                        .includes(:user, :payments, orders: [:haul, { order_lines: %i[product size] }])
    load_customers
  rescue Date::Error
    render_not_found
  end

  private

  # Each Customer's delivery address, and which Customers are New.
  def load_customers
    memberships = @hauler.customer_memberships
    @addresses = memberships.where(user_id: @hand_offs.map(&:user_id)).pluck(:user_id, :delivery_address).to_h
    @new_customer_ids = memberships.new_customers.pluck(:user_id).to_set
  end

  def set_hauler
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_deliveries?, @hauler
  end
end
