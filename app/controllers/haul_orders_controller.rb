# frozen_string_literal: true

# The Crew's table of every Order in one Haul, a column per Size, with New
# Customers marked. Customers see their own Orders through OrdersController.
class HaulOrdersController < ApplicationController
  def index
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :manage_hauls?, @haul.hauler
    @sizes = Size.joins(:product).where(products: { haul_id: @haul.id }).includes(:product).order(:product_id, :id)
    @orders = @haul.orders.includes(:user, order_lines: :product)
    @new_customer_ids = @haul.hauler.new_customer_ids
  end
end
