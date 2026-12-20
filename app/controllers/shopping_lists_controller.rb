# frozen_string_literal: true

# The Crew's shopping list for a Haul: how much of each Product to buy.
class ShoppingListsController < ApplicationController
  def show
    @haul = Haul.find(params.expect(:haul_id))
    authorize! :manage_hauls?, @haul.hauler
    @shopping_list = @haul.shopping_list
  end
end
