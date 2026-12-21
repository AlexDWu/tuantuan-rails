# frozen_string_literal: true

# A person who orders from a Hauler. People join through the Hauler's Join
# Link and are active straight away (ADR 0006). A removed membership is a
# Removed Customer: they can't order, and the Join Link won't let them back.
class CustomerMembership < ApplicationRecord
  include DollarAmount

  belongs_to :hauler
  belongs_to :user

  enum :status, { active: 'active', removed: 'removed' }, default: :active, validate: true

  validates :user, uniqueness: { scope: :hauler_id, message: 'is already a Customer' }
  validates :joined_at, presence: true
  # This Customer's own delivery fee, such as $0 for a neighbour; blank
  # charges the Hauler's flat fee (ADR 0004).
  dollar_amount :delivery_fee
  # Where their Deliveries go. Given once, when they first choose Delivery.
  normalizes :delivery_address, with: ->(address) { address.strip.presence }

  validates :delivery_fee_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  # Makes `user` an active Customer of `hauler` through its Join Link, unless
  # they already are. Returns the membership, which is `removed?` for a
  # Removed Customer: removal sticks.
  def self.join(hauler:, user:)
    hauler.customer_memberships.find_or_create_by!(user:) { it.joined_at = Time.current }
  rescue ActiveRecord::RecordNotUnique
    retry # opened twice at once; the other request made it
  end

  # New Customers (ADR 0006): active, and no Hand-off of theirs with this
  # Hauler handed over yet.
  scope :new_customers, lambda {
    active.where.not(HandOff.handed_over.where('hand_offs.hauler_id = customer_memberships.hauler_id')
                            .where('hand_offs.user_id = customer_memberships.user_id').arel.exists)
  }

  # A New Customer (ADR 0006) hasn't yet received an Order at a Hand-off, so
  # strangers stand out to the Crew. Worked out, not stored.
  def new_customer?
    active? && !hauler.hand_offs.handed_over.exists?(user_id:)
  end

  # This person's Orders with the Hauler that they haven't received yet (not
  # in a Hand-off handed over), by Cutoff.
  def open_orders
    Order.joins(:haul).left_joins(:hand_off)
         .where(user_id:, hauls: { hauler_id: }, hand_offs: { handed_over_at: nil })
         .includes(:haul, :order_lines).order('hauls.cutoff', :id)
  end

  # Takes this person off the Customer list. `choices` maps each open Order's
  # id to "cancel" or "keep"; nothing is cancelled unasked, because the Hauler
  # may already have bought the produce (ADR 0006). Returns false, with an
  # error, unless every open Order has a choice.
  def remove(choices)
    choices = choices.to_h.transform_keys(&:to_i)
    orders = open_orders.to_a
    return choice_missing unless orders.all? { |order| REMOVAL_CHOICES.include?(choices[order.id]) }

    transaction do
      orders.select { |order| choices[order.id] == 'cancel' }.each(&:destroy!)
      removed!
    end
  end

  REMOVAL_CHOICES = %w[cancel keep].freeze

  private

  def choice_missing
    errors.add(:base, 'Choose whether to cancel or keep each Order')
    nil
  end
end
