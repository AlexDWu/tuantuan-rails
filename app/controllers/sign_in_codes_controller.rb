# frozen_string_literal: true

# Step 1 of signing in: the person gives their phone number and we text them a
# code. Step 2 (typing the code in) is SessionsController#create.
class SignInCodesController < ApplicationController
  # Code requests allowed per hour. Development raises these so agents can sign
  # in over and over (config/environments/development.rb).
  PER_PHONE_LIMIT = Rails.configuration.x.sign_in_codes.per_phone_limit || 5
  PER_IP_LIMIT = Rails.configuration.x.sign_in_codes.per_ip_limit || 20

  allow_unauthenticated_access

  # Each text costs money, so cap requests (ADR 0001). The IP limit runs first.
  rate_limit to: PER_IP_LIMIT, within: 1.hour, only: :create, name: 'per-ip', with: :too_many_requests
  rate_limit to: PER_PHONE_LIMIT, within: 1.hour, only: :create, name: 'per-phone',
             by: :rate_limit_phone, with: :too_many_requests

  # The "enter your code" page, for the number we just texted.
  def show
    @phone = session[:sign_in_phone]
    redirect_to new_session_path if @phone.blank?
  end

  def create
    phone = PhoneNumber.normalize(params[:phone])
    return refuse('Enter a valid phone number, like 415 555 0101.') if phone.nil?

    SignInCodes.sender.send_code(phone)
    session[:sign_in_phone] = phone
    redirect_to sign_in_code_path
  rescue SignInCodes::SendFailed => e
    Rails.logger.warn(e.message)
    refuse('We couldn’t send a code to that number. Check it and try again.')
  end

  private

  def rate_limit_phone
    PhoneNumber.normalize(params[:phone]) || request.remote_ip
  end

  def too_many_requests
    refuse('Too many codes asked for. Wait a while and try again.', status: :too_many_requests)
  end

  def refuse(error, status: :unprocessable_content)
    @error = error
    render 'sessions/new', status:
  end
end
