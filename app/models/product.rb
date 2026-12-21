# frozen_string_literal: true

# Something a Hauler offers in a Haul, sold in one or more Sizes. An optional
# limit caps how much can be ordered across every Order, in the Product's own
# units (a half-box Size uses 0.5 of a box).
class Product < ApplicationRecord
  # Drives the photo field's accept list in products/_form. Listing HEIC there
  # means iPhones upload it as-is; thumbnails convert it to PNG for browsers.
  IMAGE_TYPES = %w[image/png image/gif image/jpeg image/webp image/heic image/heif].freeze

  belongs_to :haul
  belongs_to :copied_from, class_name: 'Product', optional: true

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

  # Products whose name contains `text`, ignoring case.
  scope :named_like, ->(text) { where('products.name LIKE ?', "%#{sanitize_sql_like(text.strip)}%") }
  validates :limit, numericality: { greater_than: 0 }, allow_nil: true
  validate :at_least_one_size
  validate :images_are_supported_types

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

  # An unsaved copy of this Product, with its Sizes and prices, linked back to
  # it. Photos are re-attached from the same stored files, not duplicated
  # (ADR 0008). Put it in a Haul with `haul.products << copy` or `copy(haul:)`.
  def copy(haul: nil)
    Product.new(name:, limit:, haul:, copied_from: self).tap do |copy|
      sizes.each { |size| copy.sizes.build(size.slice(:name, :price_cents, :units)) }
      copy.images.attach(images.map(&:blob)) if images.any?
    end
  end

  private

  def at_least_one_size
    errors.add(:sizes, 'needs at least one Size') if sizes.reject(&:marked_for_destruction?).empty?
  end

  # Active Storage sets content_type from the file's signature when it has one,
  # so a renamed PDF is caught. A file with no signature (plain text) falls back
  # to the declared type, so a client that lies can still get one through; it
  # is then left out of the page rather than shown.
  def images_are_supported_types
    return if images.all? { |image| IMAGE_TYPES.include?(image.content_type) }

    errors.add(:images, 'must be PNG, GIF, JPEG, WebP or HEIC')
  end
end
