# frozen_string_literal: true

# Signing in and out. Signing in is two steps: SignInCodesController texts a
# code to the person's phone, then they type it in here (#create) on the same
# page, which works inside WeChat's in-app browser.
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]

  def new; end

  def create
    @phone = session[:sign_in_phone]
    return redirect_to(new_session_path) if @phone.blank?

    if SignInCodes.sender.correct_code?(@phone, params[:code])
      sign_in User.for_phone!(session.delete(:sign_in_phone))
    else
      @error = 'That code didn’t work. Check the text and try again.'
      render 'sign_in_codes/show', status: :unprocessable_content
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private

  # First-timers give their name before going where they were headed.
  def sign_in(user)
    start_new_session_for(user)
    redirect_to user.needs_name? ? edit_profile_path : after_authentication_url
  end
end
