# frozen_string_literal: true

# One way a User signs in: a provider plus that provider's id for them.
# Phase 1 only has `phone`, whose uid is the E.164 number.
class Identity < ApplicationRecord
  PHONE = 'phone'

  belongs_to :user

  validates :provider, presence: true
  validates :uid, presence: true, uniqueness: { scope: :provider }
end
