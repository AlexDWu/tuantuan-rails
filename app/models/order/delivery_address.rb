# frozen_string_literal: true

# Where a Delivery takes an Order. A Customer gives their delivery address the
# first time they choose Delivery, and it's remembered on their Customer
# membership for every later Order (ADR 0004).
class Order
  module DeliveryAddress
    extend ActiveSupport::Concern

    included do
      validate :delivery_address_given, on: :customer
      before_save :remember_delivery_address
    end

    # The address on the Customer's membership, until a new one is given on
    # the form.
    def delivery_address
      @delivery_address || customer_membership&.delivery_address
    end

    def delivery_address=(address)
      @delivery_address = address.to_s.strip.presence
    end

    # The Customer's delivery fee, for the form to show next to Delivery.
    def delivery_fee_cents
      haul&.hauler&.delivery_fee_cents_for(user)
    end

    private

    def customer_membership
      @customer_membership ||= haul && user && haul.hauler.customer_memberships.find_by(user:)
    end

    def delivery_address_given
      return unless chosen_hand_off_method&.delivery?

      errors.add(:base, 'Give a delivery address') if delivery_address.blank?
    end

    def remember_delivery_address
      return unless @delivery_address && customer_membership
      return if @delivery_address == customer_membership.delivery_address

      customer_membership.update!(delivery_address: @delivery_address)
    end
  end
end
