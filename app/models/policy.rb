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

  # Open a Haul's link. Draft Hauls are only for the Crew (#16 narrows the
  # rest to Customers and what the Hauler lets Visitors see).
  def view_haul?(haul)
    !haul.draft? || crew?(haul.hauler)
  end

  # Rename the Hauler or change its link name.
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

  private

  attr_reader :user

  def crew?(hauler)
    user.present? && hauler.crew_memberships.exists?(user:)
  end

  def owner?(hauler)
    user.present? && hauler.crew_memberships.owner.exists?(user:)
  end
end
