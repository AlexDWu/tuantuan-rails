# frozen_string_literal: true

# When a Hauler ends up with less of a Product than was ordered, including none
# at all. The Crew say how much they received and decide how much each Order
# line gets, starting from a suggestion of oldest Order first (ADR 0003).
# Amounts are in the Product's own units: a half box line given 1 gets 2 half
# boxes. Receiving 0 cancels the Product from every Order.
#
#   shortfall = Shortfall.new(product:, received: 3)
#   shortfall.allocation          # => { line_id => suggested units, ... }
#   shortfall.allocation = { '12' => '1', '13' => '' } # the Crew's amounts
#   shortfall.save                # false if more is handed out than received
class Shortfall
  include ActiveModel::Model

  attr_reader :product, :received

  validates :received, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validate :amounts_are_numbers
  validate :within_received

  def initialize(product:, received: nil)
    @product = product
    self.received = received
  end

  def received=(value)
    @received = to_amount(value)
  end

  # Orders with this Product, oldest first.
  def orders
    @orders ||= product.haul.orders.where(id: product.order_lines.select(:order_id))
                       .includes(:user, order_lines: :size).order(:created_at, :id).to_a
  end

  # Every Order line for this Product, in placement order.
  def lines
    orders.flat_map { |order| order.order_lines.select { |line| line.product_id == product.id } }
  end

  def ordered_units
    lines.sum(&:units)
  end

  # How much each line gets, in Product units, by line id: Tuantuan's
  # suggestion until the Crew give their own amounts.
  def allocation
    @allocation ||= lines.map(&:id).zip(Shortfall::Suggestion.split(received: received_units,
                                                                    wanted: lines.map(&:units))).to_h
  end

  # The Crew's amounts by line id. A cleared or missing amount is 0.
  def allocation=(units_by_line_id)
    units_by_line_id = units_by_line_id.to_h.transform_keys(&:to_s)
    @allocation = lines.to_h { |line| [line.id, to_amount(units_by_line_id[line.id.to_s].presence || 0)] }
  end

  def handed_out
    allocation.values.grep(Numeric).sum
  end

  # Customers on these Orders who are New: an active Customer with no
  # Hand-off handed over yet. Hand-offs don't exist yet, so for now every
  # active Customer is New.
  # TODO: use the single New Customer check from #18 once it lands.
  def new_customer?(user)
    new_customer_ids.include?(user.id)
  end

  # Sets each line to its amount, converted back to its own Size, and records
  # that the Crew changed each Order. A line given 0 is taken off its Order.
  def save
    return false unless valid?

    saved = false
    ActiveRecord::Base.transaction do
      lines.each { |line| line.quantity = quantity_for(line) }
      orders.each { |order| order.save_as_crew || raise(ActiveRecord::Rollback) }
      saved = true
    end
    saved
  end

  private

  # The line's amount in its own Size: 1 box is 2 half boxes.
  def quantity_for(line)
    (allocation[line.id] / (line.size&.units || 1)).round(3)
  end

  def received_units
    received.is_a?(Numeric) ? received : 0
  end

  def new_customer_ids
    @new_customer_ids ||= product.haul.hauler.customer_memberships.active
                                 .where(user_id: orders.map(&:user_id)).pluck(:user_id).to_set
  end

  def to_amount(value)
    return value if value.nil? || value.is_a?(Numeric)
    return if value.to_s.strip.empty?

    BigDecimal(value.to_s.strip)
  rescue ArgumentError
    :invalid
  end

  def amounts_are_numbers
    return if allocation.values.all? { |units| units.is_a?(Numeric) && units >= 0 }

    errors.add(:base, 'Amounts must be 0 or more')
  end

  def within_received
    return unless received.is_a?(Numeric) && errors.none?
    return if handed_out <= received

    errors.add(:base, "#{format_units(handed_out)} handed out but only #{format_units(received)} received")
  end

  def format_units(amount)
    ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 3, strip_insignificant_zeros: true)
  end
end
