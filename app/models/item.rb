# frozen_string_literal: true

class Item < ApplicationRecord
  # Keep in step with the file field's accept list in items/_form. Listing HEIC
  # there means iPhones upload it as-is; thumbnails convert it to PNG for browsers.
  IMAGE_TYPES = %w[image/png image/gif image/jpeg image/webp image/heic image/heif].freeze

  belongs_to :haul

  has_many_attached :images, dependent: :destroy do |attachable|
    attachable.variant :thumb, resize_to_limit: [100, 100], preprocessed: true
    attachable.variant :standard, resize_to_limit: [256, 256], preprocessed: true
  end

  validate :images_are_supported_types

  private

  # Active Storage sets content_type from the file's signature when it has one,
  # so a renamed PDF is caught. A file with no signature (plain text) falls back
  # to the declared type, so a client that lies can still get one through; it
  # then shows as a broken thumbnail rather than an error page.
  def images_are_supported_types
    return if images.all? { |image| IMAGE_TYPES.include?(image.content_type) }

    errors.add(:images, 'must be PNG, GIF, JPEG, WebP or HEIC')
  end
end
