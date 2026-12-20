# frozen_string_literal: true

# A person on a Hauler's Crew. Exactly one per Hauler is the Owner (ADR 0005).
class CrewMembership < ApplicationRecord
  belongs_to :hauler
  belongs_to :user

  enum :role, { owner: 'owner', crew: 'crew' }, validate: true

  validates :user, uniqueness: { scope: :hauler_id, message: 'is already on the Crew' }
end
