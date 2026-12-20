# frozen_string_literal: true

# Resolving a Shortfall (ADR 0003). The Crew first say how much of the Product
# they received, then see every Order with it, pre-filled with a suggestion
# of oldest Order first, and save the amounts they choose.
class ShortfallsController < ApplicationController
  before_action :set_shortfall

  def show
    return if params[:received].nil?

    @shortfall.received = params[:received]
    render :show, status: :unprocessable_content unless @shortfall.valid?
  end

  def update
    @shortfall.received = params[:received]
    @shortfall.allocation = params.fetch(:units, {}).permit(*@shortfall.lines.map { |line| line.id.to_s })

    if @shortfall.save
      redirect_to haul_shopping_list_path(@haul), notice: shortfall_notice
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_shortfall
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :edit_orders?, @haul.hauler
    @product = @haul.products.find(params.expect(:product_id))
    @shortfall = Shortfall.new(product: @product)
  end

  def shortfall_notice
    if @shortfall.received.zero?
      "#{@product.name} cancelled from every Order"
    else
      "#{@product.name} shared out"
    end
  end
end
