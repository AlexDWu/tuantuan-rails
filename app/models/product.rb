# frozen_string_literal: true

# Something a Hauler offers in a Haul, sold in one or more Sizes. An optional
# limit caps how much can be ordered across every Order, in the Product's own
# units (a half-box Size uses 0.5 of a box).
class Product < ApplicationRecord
  belongs_to :haul

  # Order lines go first: a Size refuses to go while lines still use it.
  has_many :order_lines, dependent: :destroy
  has_many :sizes, -> { order(:id) }, dependent: :destroy, inverse_of: :product
  accepts_nested_attributes_for :sizes, allow_destroy: true,
                                        reject_if: ->(attrs) { attrs.values_at('name', 'price').all?(&:blank?) }

  has_many_attached :images, dependent: :destroy do |attachable|
    attachable.variant :thumb, resize_to_limit: [100, 100], preprocessed: true
    attachable.variant :standard, resize_to_limit: [256, 256], preprocessed: true
  end

  validates :name, presence: true
  validates :limit, numericality: { greater_than: 0 }, allow_nil: true
  validate :at_least_one_size

  # How much has been ordered across all Orders, in Product units. Lines
  # without a Size (custom lines) count their quantity as Product units.
  def ordered_units(excluding_order: nil)
    lines = order_lines.left_joins(:size)
    lines = lines.where.not(order_id: excluding_order.id) if excluding_order&.persisted?
    lines.sum('order_lines.quantity * COALESCE(sizes.units, 1)')
  end

  # What's left under the limit, or nil when there's no limit.
  def remaining_units(excluding_order: nil)
    return if limit.nil?

    [limit - ordered_units(excluding_order:), 0].max
  end

  private

  def at_least_one_size
    errors.add(:sizes, 'needs at least one Size') if sizes.reject(&:marked_for_destruction?).empty?
  end
end
