# frozen_string_literal: true

# A person on a Hauler's Crew. Exactly one per Hauler is the Owner (ADR 0005).
class CrewMembership < ApplicationRecord
  belongs_to :hauler
  belongs_to :user

  enum :role, { owner: 'owner', crew: 'crew' }, validate: true

  validates :user, uniqueness: { scope: :hauler_id, message: 'is already on the Crew' }

  # Puts whoever has `phone` (as typed) on the Crew, creating the person if
  # they haven't signed in yet. Returns the membership; check `persisted?`
  # and show `errors` if it isn't.
  def self.add(hauler:, phone:)
    membership = new(hauler:, role: :crew)
    number = PhoneNumber.normalize(phone)
    return membership.tap { it.errors.add(:base, 'That doesn’t look like a phone number') } unless number

    transaction do
      membership.user = User.for_phone!(number)
      membership.save || raise(ActiveRecord::Rollback)
    end
    membership
  end
end
