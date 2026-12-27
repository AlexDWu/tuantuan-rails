# frozen_string_literal: true

class Haul < ApplicationRecord
  # Path segments under /<hauler> the app uses, such as the Join Link at
  # /<hauler>/join/<token>.
  RESERVED_LINK_NAMES = %w[join].freeze

  belongs_to :hauler
  belongs_to :copied_from, class_name: 'Haul', optional: true

  include LinkNamed

  validates :name, presence: true, length: { minimum: 3 }
  validates :cutoff, presence: true
  validates :link_name, uniqueness: { scope: :hauler_id },
                        exclusion: { in: RESERVED_LINK_NAMES, message: 'is reserved' }

  enum :status, { draft: 'draft', open: 'open' }, default: :draft, validate: true
  validate :copied_from_same_hauler

  # Orders first: their lines point at the Products' Sizes.
  has_many :orders, dependent: :destroy
  has_many :products, -> { order(:id) }, dependent: :destroy, inverse_of: :haul
  # The Pickups Customers can choose from. Copies of a Haul don't offer them:
  # a Pickup is at a time, and last week's has passed.
  has_many :haul_pickups, dependent: :delete_all
  has_many :pickups, through: :haul_pickups
  # `delivery_on`: the date the Haul offers Delivery, or nil for none. Copies
  # don't carry it over, for the same reason.

  before_validation :default_link_name, on: :create
  after_validation :forget_made_link_name, on: :create

  # Open and before the Cutoff: what a Hauler's page lists.
  scope :accepting_orders, ->(at = Time.current) { open.where(cutoff: at..) }

  # A new draft Haul with this one's Products, Sizes, prices and photos
  # (ADR 0008), linked back to this Haul. Unsaved, so the caller can check
  # `save` and show errors; saving it saves the copied Products too.
  def copy(**attributes)
    hauler.hauls.build(**attributes, status: :draft, copied_from: self).tap do |copy|
      products.includes(:sizes, images_attachments: :blob).find_each { |product| copy.products << product.copy }
    end
  end

  def self.from_sqid(sqid)
    find(Sqids.new.decode(sqid).first)
  end

  def sqid
    Sqids.new.encode([id])
  end

  # Each Product with how much of it is ordered across all Orders, in Product
  # units (see Product#ordered_units), by name, for the Crew's shopping list.
  def shopping_list
    totals = OrderLine.joins(:product).left_joins(:size).where(products: { haul_id: id })
                      .group(:product_id).sum('order_lines.quantity * COALESCE(sizes.units, 1)')
    products.reorder(:name).map { |product| [product, totals.fetch(product.id, 0)] }
  end

  def closed?(at = Time.current)
    cutoff <= at
  end

  def accepting_orders?
    open? && !closed?
  end

  private

  def copied_from_same_hauler
    errors.add(:copied_from, 'must be one of this Hauler’s Hauls') if copied_from && copied_from.hauler_id != hauler_id
  end

  def former_link_names_of_others
    FormerLinkName.joins(:haul).where(hauls: { hauler_id: }).where.not(haul_id: id)
  end

  # A Haul made without a link name gets one from its name, numbered if the
  # Hauler already has it: "Saturday Haul" -> saturday-haul, saturday-haul-2.
  def default_link_name
    return if link_name.present? || hauler.nil?

    base = name.to_s.parameterize.first(26).delete_suffix('-')
    self.link_name = first_free_link_name(base) if base.present?
    @link_name_made = link_name.present?
  end

  # A link name made from a name that was then rejected goes back to blank,
  # so the form doesn't send it again and it's made from the corrected name.
  # One that is itself the problem stays, with its error, for the Crew to
  # change.
  def forget_made_link_name
    self.link_name = nil if @link_name_made && errors.any? && errors[:link_name].none?
    @link_name_made = false
  end

  def first_free_link_name(base)
    taken = hauler.hauls.where('link_name = ? OR link_name LIKE ?', base, "#{base}-%").pluck(:link_name)
    candidate = base
    number = 1
    candidate = "#{base}-#{number += 1}" while taken.include?(candidate)
    candidate
  end
end
