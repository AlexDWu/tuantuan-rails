# frozen_string_literal: true

# The Hauler adds, edits and removes a Haul's Products and their Sizes, while
# the Haul is a draft or open.
class ProductsController < ApplicationController
  before_action :set_haul
  before_action :set_product, only: %i[edit update destroy]

  def edit
    @product.sizes.build
  end

  def create
    @product = @haul.products.build(product_params)

    if @product.save
      redirect_to haul_path(@haul), notice: "#{@product.name} added"
    else
      (2 - @product.sizes.size).times { @product.sizes.build }
      render 'hauls/show', status: :unprocessable_content
    end
  end

  def update
    if @product.update(product_params)
      redirect_to haul_path(@haul), notice: "#{@product.name} saved"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @product.destroy
    redirect_to haul_path(@haul), status: :see_other
  end

  private

  def set_haul
    @haul = Haul.find(params.expect(:haul_id))
    raise ActionController::RoutingError, 'Not Found' if @haul.user != current_user
  end

  def set_product
    @product = @haul.products.find(params.expect(:id))
  end

  def product_params
    params.expect(product: [:name, :limit, { images: [], sizes_attributes: [%i[id name price units _destroy]] }])
  end
end
