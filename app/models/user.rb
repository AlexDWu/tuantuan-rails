# frozen_string_literal: true

# A person. One account per phone number, whatever Haulers they order from or
# crew for. Sign-in methods are Identities, so others can be added later.
class User < ApplicationRecord
  has_many :identities, dependent: :destroy
  has_many :sessions, dependent: :destroy
  has_many :crew_memberships, dependent: :destroy
  has_many :haulers, through: :crew_memberships
  has_many :customer_memberships, dependent: :destroy
  has_many :orders
  has_many :hand_offs

  validates :phone, presence: true, uniqueness: true, format: { with: PhoneNumber::E164 }
  validates :name, presence: true, length: { maximum: 60 }, on: :profile

  # The person who owns this phone number, created (with a phone Identity)
  # the first time it signs in. `phone` must already be E.164.
  def self.for_phone!(phone)
    Identity.find_by(provider: Identity::PHONE, uid: phone)&.user ||
      transaction do
        user = find_or_create_by!(phone:)
        user.identities.create!(provider: Identity::PHONE, uid: phone)
        user
      end
  end

  # What the Crew and Customers see this person called: their name, or their
  # phone number until they give one.
  def display_name
    name.presence || phone
  end

  def needs_name?
    name.blank?
  end
end
