# frozen_string_literal: true

class Order < ApplicationRecord
  belongs_to :user
  belongs_to :haul

  has_many :products, through: :haul

  has_many :order_lines, -> { order(:product_id, :size_id, :id) }, dependent: :destroy, inverse_of: :order
  accepts_nested_attributes_for :order_lines,
                                reject_if: ->(attrs) { attrs['id'].blank? && attrs['quantity'].to_d.zero? }

  # A note the Crew keep for themselves, such as "Alex is picking up for this one".
  normalizes :note, with: ->(note) { note.strip.presence }

  validates :haul, uniqueness: { scope: :user_id, message: 'already has an order from you' }
  # The Cutoff and Product limits bind Customers. The Crew can change any Order
  # at any time, to apply what they agreed with a Customer (ADR 0003).
  validate :haul_accepting_orders, on: :customer
  validate :products_within_limits, on: :customer

  # A line set to zero is no longer wanted.
  before_save { order_lines.each { |line| line.mark_for_destruction if line.quantity.zero? } }

  # Saves changes a Customer made: whole quantities only (see OrderLine).
  def save_as_customer
    save(context: :customer)
  end

  # Saves changes the Crew made: part Sizes, custom lines and prices, a note.
  # A change to an Order already placed is recorded so the Customer can see
  # that the Crew changed it.
  def save_as_crew
    self.changed_by_crew_at = Time.current if persisted? && changed_by_crew?
    save
  end

  # Adds a zero-quantity line for each Size on the haul that this order
  # doesn't have yet, so the form shows every Size, including Products the
  # Hauler added after the order was placed.
  def build_missing_order_lines
    ordered_size_ids = order_lines.map(&:size_id)
    haul.products.includes(:sizes).order(:id).flat_map(&:sizes).each do |size|
      next if ordered_size_ids.include?(size.id)

      order_lines.build(size:, product: size.product, quantity: 0, unit_price_cents: size.price_cents)
    end
    self
  end

  def total_cents
    live_lines.sum(&:total_cents)
  end

  private

  # Whether this save changes anything: the note, or a line added, changed or
  # removed (set to zero).
  def changed_by_crew?
    changed? || order_lines.any? do |line|
      line.new_record? ? line.quantity.nonzero? : line.changed? || line.quantity.zero?
    end
  end

  def live_lines
    order_lines.reject(&:marked_for_destruction?)
  end

  def haul_accepting_orders
    return if haul.nil?

    if haul.draft?
      errors.add(:haul, 'is not open for orders yet')
    elsif haul.closed?
      errors.add(:haul, 'is closed for orders')
    end
  end

  # Checks each limited Product this save changes against everything ordered
  # in every other Order, with Sizes converted to Product units. Validation
  # runs inside the save's transaction; locking the Products makes a second
  # Order for the same Product wait for this one (SQLite's IMMEDIATE
  # transactions already serialise writers).
  def products_within_limits
    Product.where(id: changed_product_ids).where.not(limit: nil).lock.each do |product|
      left = product.remaining_units(excluding_order: self)
      next if units_wanted(product) <= left

      left = ActiveSupport::NumberHelper.number_to_rounded(left, precision: 3, strip_insignificant_zeros: true)
      errors.add(:base, "Only #{left} of #{product.name} left")
    end
  end

  def changed_product_ids
    order_lines.select { |line| line.new_record? || line.changed? }.map(&:product_id).uniq
  end

  def units_wanted(product)
    live_lines.select { |line| line.product_id == product.id }.sum(&:units)
  end
end
