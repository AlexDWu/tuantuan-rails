# frozen_string_literal: true

# A person or small team that hauls produce and sells it to their own
# Customers. Run by its Crew, one of whom is the Owner (ADR 0005). Its link
# name becomes its page, /<link_name> (ADR 0002).
class Hauler < ApplicationRecord
  # First path segments the app uses or may use, so a Hauler's page can't
  # shadow them. test/models/hauler_test.rb checks every top-level route is here.
  RESERVED_LINK_NAMES = %w[
    about account admin api app assets cable hand_offs haulers hauls help join login logout
    new orders pickup_spots pickups profile rails recede_historical_location refresh_historical_location
    resume_historical_location runs search session settings signin signup up
  ].freeze

  has_many :crew_memberships, dependent: :destroy
  has_many :crew, through: :crew_memberships, source: :user
  has_many :hauls, dependent: :destroy
  # Every Product this Hauler has offered, in any Haul.
  has_many :products, through: :hauls
  has_many :customer_memberships, dependent: :destroy
  # After Hauls: their Orders let go of the Hand-offs first.
  has_many :hand_offs, dependent: :destroy
  has_many :pickup_spots, dependent: :destroy
  has_many :pickups, through: :pickup_spots

  # The Join Link's token (ADR 0006). Resetting it stops the old Join Link.
  has_secure_token :join_token, length: 24

  # What a Visitor sees on the Hauler's pages. Nobody but Customers and Crew
  # ever sees the order form.
  enum :visitor_view, { hidden: 'hidden', products: 'products', products_and_prices: 'products_and_prices' },
       prefix: true, default: :hidden, validate: true

  include LinkNamed
  include DollarAmount

  # The flat fee for a Delivery, unless a Customer has their own (ADR 0004).
  dollar_amount :delivery_fee

  validates :name, presence: true, length: { maximum: 60 }
  validates :delivery_fee_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :link_name, uniqueness: true, exclusion: { in: RESERVED_LINK_NAMES, message: 'is reserved' }
  validate :exactly_one_owner

  # Starts a Hauler with `owner` as its Owner. Unsaved, so the caller can
  # check `save` and show errors.
  def self.start(owner:, **)
    new(**).tap { |hauler| hauler.crew_memberships.build(user: owner, role: :owner) }
  end

  # "Add from history" (ADR 0008): the newest Product for each name this
  # Hauler has offered outside `excluding_haul`, optionally only names
  # containing `search`. Newest means from the Haul with the latest Cutoff.
  def past_products(search = nil, excluding_haul: nil, limit: 50)
    products = self.products.includes(:sizes, images_attachments: :blob)
                   .reorder('hauls.cutoff DESC, products.id DESC')
    products = products.where.not(haul_id: excluding_haul.id) if excluding_haul
    products = products.named_like(search) if search.present?
    products.uniq { |product| product.name.strip.downcase }.first(limit)
  end

  # `user`'s Customer membership with this Hauler, removed or not; nil if
  # they've never been a Customer. It holds their delivery fee and address.
  def customer_membership_for(user)
    customer_memberships.find_by(user:)
  end

  # Whether `user` (nil when signed out) is a Removed Customer: taken off
  # the Customer list, so a Join Link won't let them back in (ADR 0006).
  def removed_customer?(user)
    user.present? && customer_memberships.removed.exists?(user:)
  end

  # What a Delivery to `user` costs: their own fee if the Crew set one,
  # otherwise the flat fee.
  def delivery_fee_cents_for(user)
    customer_membership_for(user)&.delivery_fee_cents || delivery_fee_cents
  end

  # The user ids of this Hauler's New Customers (ADR 0006), for the Crew's
  # lists to mark them.
  def new_customer_ids
    customer_memberships.new_customers.pluck(:user_id).to_set
  end

  def owner
    crew_memberships.find(&:owner?)&.user
  end

  def reset_join_link!
    regenerate_join_token
  end

  def to_s = name

  private

  def former_link_names_of_others
    FormerLinkName.where.not(hauler_id: id)
  end

  def exactly_one_owner
    errors.add(:base, 'must have exactly one Owner') unless crew_memberships.one?(&:owner?)
  end
end
