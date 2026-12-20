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

  private

  attr_reader :user

  def crew?(hauler)
    user.present? && hauler.crew_memberships.exists?(user:)
  end
end
