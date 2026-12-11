# frozen_string_literal: true

class Order < ApplicationRecord
  belongs_to :user
  belongs_to :haul

  has_many :items, through: :haul

  has_many :item_orders, dependent: :destroy
  accepts_nested_attributes_for :item_orders
end
