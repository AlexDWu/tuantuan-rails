# frozen_string_literal: true

# A person who orders from a Hauler. People join through the Hauler's Join
# Link and are active straight away (ADR 0006). A removed membership is a
# Removed Customer: they can't order, and the Join Link won't let them back.
class CustomerMembership < ApplicationRecord
  belongs_to :hauler
  belongs_to :user

  enum :status, { active: 'active', removed: 'removed' }, default: :active, validate: true

  validates :user, uniqueness: { scope: :hauler_id, message: 'is already a Customer' }
  validates :joined_at, presence: true
  validates :delivery_fee_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  # Makes `user` an active Customer of `hauler` through its Join Link, unless
  # they already are. Returns the membership, which is `removed?` for a
  # Removed Customer: removal sticks.
  def self.join(hauler:, user:)
    hauler.customer_memberships.find_or_create_by!(user:) { it.joined_at = Time.current }
  rescue ActiveRecord::RecordNotUnique
    retry # opened twice at once; the other request made it
  end
end
