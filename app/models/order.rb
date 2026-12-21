# frozen_string_literal: true

class Order < ApplicationRecord
  belongs_to :user
  belongs_to :haul
  # Where the Customer receives the Order. Chosen through `hand_off_method`.
  belongs_to :hand_off, optional: true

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
  validate :hand_off_method_offered
  include DeliveryAddress

  before_save :join_hand_off
  after_save :discard_previous_hand_off, if: :saved_change_to_hand_off_id?
  after_destroy { hand_off&.discard_if_empty }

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

  # The ways the Haul offers to get this Order to the Customer.
  def hand_off_methods
    @hand_off_methods ||= haul ? HandOffMethod.offered_by(haul) : []
  end

  # The key of the chosen HandOffMethod (see HandOffMethod#key), for forms.
  # When the Haul offers only one, that one is chosen.
  def hand_off_method
    @hand_off_method_key || HandOffMethod.of(hand_off)&.key || (hand_off_methods.first.key if hand_off_methods.one?)
  end

  def hand_off_method=(key)
    @hand_off_method_key = key.presence
  end

  private

  # Whether this save changes anything: the note, or a line added, changed or
  # removed (set to zero).
  def changed_by_crew?
    changed? || hand_off_method_changed? || order_lines.any? do |line|
      line.new_record? ? line.quantity.nonzero? : line.changed? || line.quantity.zero?
    end
  end

  def live_lines
    order_lines.reject(&:marked_for_destruction?)
  end

  # A newly chosen method must be one the Haul offers. An Order already in a
  # Hand-off keeps it even if the Haul stops offering that Pickup. A Haul
  # offering one Pickup sends every Order there; when it offers several, a
  # Customer must choose, while the Crew can leave an older Order without one.
  def hand_off_method_offered
    return if (@chosen_hand_off_method = chosen_hand_off_method)

    if @hand_off_method_key
      errors.add(:base, "Choose #{HandOffMethod.one_of(hand_off_methods)} this Haul offers")
    elsif hand_off.nil? && hand_off_methods.many? && validation_context == :customer
      errors.add(:base, "Choose #{HandOffMethod.a(hand_off_methods)}")
    end
  end

  # The method this save puts the Order in, or nil to leave it where it is.
  def chosen_hand_off_method
    if @hand_off_method_key
      hand_off_methods.find { it.key == @hand_off_method_key }
    elsif hand_off.nil? && hand_off_methods.one?
      hand_off_methods.first
    end
  end

  # Whether this save moves the Order to another Hand-off.
  def hand_off_method_changed?
    !@hand_off_method_key.nil? && @hand_off_method_key != HandOffMethod.of(hand_off)&.key
  end

  def join_hand_off
    self.hand_off = @chosen_hand_off_method.hand_off_for(self) if @chosen_hand_off_method
  end

  def discard_previous_hand_off
    previous_id = hand_off_id_before_last_save
    HandOff.find_by(id: previous_id)&.discard_if_empty if previous_id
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
