# frozen_string_literal: true

# Who may do what. Every permission check in the app is a method here, and
# controllers ask through `authorize!` (see Authorization). Roles are fixed
# (ADR 0005): add a question here rather than checking memberships elsewhere.
#
# A person is, for each Hauler, any of: Crew (the Owner among them), an active
# Customer, a Removed Customer, or a Visitor (anyone else, signed in or not).
# `user` is nil for someone signed out.
class Policy
  def initialize(user)
    @user = user
  end

  # Create, edit, open and delete Hauls, and see their Orders.
  def manage_hauls?(hauler)
    crew?(hauler)
  end

  # Change any Customer's Order, including after the Cutoff (ADR 0003).
  def edit_orders?(hauler)
    crew?(hauler)
  end

  # Open a Haul's link. Draft Hauls are only for the Crew. What the page shows
  # is narrowed by see_products? and see_prices?.
  def view_haul?(haul)
    !haul.draft? || crew?(haul.hauler)
  end

  # See the Hauler's open Hauls and their Products. Visitors only if the
  # Hauler shows them Products.
  def see_products?(hauler)
    insider?(hauler) || !hauler.visitor_view_hidden?
  end

  # See what each Size costs.
  def see_prices?(hauler)
    insider?(hauler) || hauler.visitor_view_products_and_prices?
  end

  # Place or change an Order. Only active Customers and Crew; never Visitors
  # or Removed Customers.
  def order_from?(hauler)
    insider?(hauler)
  end

  # Use the Join Link to become a Customer. Removal sticks (ADR 0006).
  def join?(hauler)
    !removed_customer?(hauler)
  end

  # Keep Pickup spots, make Pickups, choose which a Haul offers, and see who
  # is collecting at each Pickup.
  def manage_pickups?(hauler)
    crew?(hauler)
  end

  # See each day's Deliveries and change a Delivery's fee as a one-off
  # (ADR 0004).
  def manage_deliveries?(hauler)
    crew?(hauler)
  end

  # Mark Hand-offs handed over, record Payments, and see who still owes.
  def manage_hand_offs?(hauler)
    crew?(hauler)
  end

  # Reset the Join Link, and later see and remove Customers.
  def manage_customers?(hauler)
    crew?(hauler)
  end

  # Rename the Hauler, change its link name, or choose what Visitors see.
  def edit_hauler?(hauler)
    owner?(hauler)
  end

  # See who is on the Crew.
  def see_crew?(hauler)
    crew?(hauler)
  end

  # Add and remove Crew members. Only the Owner (ADR 0005).
  def manage_crew?(hauler)
    owner?(hauler)
  end

  # Only the Owner (ADR 0005).
  def delete_hauler?(hauler)
    owner?(hauler)
  end

  # Taken off the Hauler's Customer list: told plainly they can't order.
  def removed_customer?(hauler)
    user.present? && hauler.customer_memberships.removed.exists?(user:)
  end

  private

  attr_reader :user

  def insider?(hauler)
    crew?(hauler) || customer?(hauler)
  end

  def customer?(hauler)
    user.present? && hauler.customer_memberships.active.exists?(user:)
  end

  def crew?(hauler)
    user.present? && hauler.crew_memberships.exists?(user:)
  end

  def owner?(hauler)
    user.present? && hauler.crew_memberships.owner.exists?(user:)
  end
end
