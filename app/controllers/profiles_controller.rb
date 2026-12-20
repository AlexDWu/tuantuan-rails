# frozen_string_literal: true

# The signed-in person's own details. Asked for on first sign-in: the name is
# what Haulers see on their lists.
class ProfilesController < ApplicationController
  allow_nameless_access

  def edit
    @user = current_user
  end

  def update
    @user = current_user
    @user.assign_attributes(params.expect(user: [:name]))
    if @user.save(context: :profile)
      redirect_to after_authentication_url
    else
      render :edit, status: :unprocessable_content
    end
  end
end
