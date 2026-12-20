# frozen_string_literal: true

class Haul < ApplicationRecord
  validates :name, presence: true, length: { minimum: 3 }
  validates :close_time, presence: true

  enum :status, { draft: 'draft', open: 'open' }, default: :draft, validate: true

  has_many :products, -> { order(:id) }, dependent: :destroy, inverse_of: :haul
  has_many :orders, dependent: :destroy
  belongs_to :hauler
  belongs_to :copied_from, class_name: 'Haul', optional: true
  validate :copied_from_same_hauler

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

  def closed?(at = Time.current)
    close_time <= at
  end

  def accepting_orders?
    open? && !closed?
  end

  private

  def copied_from_same_hauler
    errors.add(:copied_from, 'must be one of this Hauler’s Hauls') if copied_from && copied_from.hauler_id != hauler_id
  end
end
