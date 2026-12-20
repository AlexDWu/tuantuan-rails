# frozen_string_literal: true

class Haul < ApplicationRecord
  validates :name, presence: true, length: { minimum: 3 }
  validates :close_time, presence: true

  enum :status, { draft: 'draft', open: 'open' }, default: :draft, validate: true

  has_many :products, -> { order(:id) }, dependent: :destroy, inverse_of: :haul
  has_many :orders, dependent: :destroy
  belongs_to :hauler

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
end
