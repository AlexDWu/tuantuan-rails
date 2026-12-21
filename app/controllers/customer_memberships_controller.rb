# frozen_string_literal: true

# A Hauler's Customer list, for the Crew. Removing a Customer asks whether to
# cancel or keep each of their open Orders (ADR 0006).
class CustomerMembershipsController < ApplicationController
  before_action :set_hauler
  before_action :set_customer, only: %i[edit update remove destroy]

  def index
    memberships = @hauler.customer_memberships.includes(:user).order(joined_at: :desc)
    @customers, @removed_customers = memberships.partition(&:active?)
  end

  # A Customer's own delivery fee (blank for the Hauler's flat fee) and
  # delivery address.
  def edit; end

  def update
    if @membership.update(params.expect(customer_membership: %i[delivery_fee delivery_address]))
      redirect_to hauler_customer_memberships_path(@hauler), notice: "#{customer_label} saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Asks about each open Order before removing.
  def remove
    @open_orders = @membership.open_orders
  end

  def destroy
    @open_orders = @membership.open_orders
    if @membership.remove(order_choices)
      redirect_to hauler_customer_memberships_path(@hauler), status: :see_other,
                                                             notice: "#{customer_label} is no longer your Customer."
    else
      @choices = order_choices
      render :remove, status: :unprocessable_content
    end
  end

  private

  def set_hauler
    @hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_customers?, @hauler
  end

  def set_customer
    @membership = @hauler.customer_memberships.active.find(params.expect(:id))
  end

  # { "<order id>" => "cancel" | "keep" } for this Customer's open Orders.
  def order_choices
    params.fetch(:orders, {}).permit(*@open_orders.map { |order| order.id.to_s }).to_h
  end

  def customer_label
    @membership.user.name.presence || @membership.user.phone
  end
end
