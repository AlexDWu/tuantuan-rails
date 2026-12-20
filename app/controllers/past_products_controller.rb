# frozen_string_literal: true

# "Add from history" (ADR 0008): while setting up a Haul, the Crew search the
# Hauler's past Products by name and bring one back into this Haul with its
# photo, Sizes and last prices.
class PastProductsController < ApplicationController
  before_action :set_haul

  def index
    @query = params[:q].to_s
    @past_products = @haul.hauler.past_products(@query, excluding_haul: @haul)
    @names_in_haul = @haul.products.map { |product| product.name.strip.downcase }
  end

  def create
    source = Product.joins(:haul).where(hauls: { hauler_id: @haul.hauler_id }).find(params.expect(:product_id))
    product = source.copy(haul: @haul)

    if product.save
      redirect_to haul_path(@haul), notice: "#{product.name} added"
    else
      redirect_to haul_past_products_path(@haul), alert: product.errors.full_messages.to_sentence
    end
  end

  private

  def set_haul
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :manage_hauls?, @haul.hauler
  end
end
