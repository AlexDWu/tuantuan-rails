# frozen_string_literal: true

# The Crew resets a Hauler's Join Link if it leaks. The old link stops working;
# existing Customers are unaffected (ADR 0006).
class JoinLinksController < ApplicationController
  def update
    hauler = Hauler.find(params.expect(:hauler_id))
    authorize! :manage_customers?, hauler
    hauler.reset_join_link!
    redirect_to hauler_path(hauler), status: :see_other,
                                     notice: 'Join Link reset. The old one no longer works; share the new one.'
  end
end
