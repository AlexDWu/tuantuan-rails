# frozen_string_literal: true

# Who may do what. Every permission check in the app is a method here, and
# controllers ask through `authorize!` (see Authorization). Roles are fixed
# (ADR 0005): add a question here rather than checking memberships elsewhere.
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

  private

  attr_reader :user

  def crew?(hauler)
    user.present? && hauler.crew_memberships.exists?(user:)
  end

  def owner?(hauler)
    user.present? && hauler.crew_memberships.owner.exists?(user:)
  end
end
