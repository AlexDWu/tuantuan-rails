# frozen_string_literal: true

# Rails 8 style session sign-in. Every action needs a signed-in person who has
# given their name, unless the controller says otherwise with
# `allow_unauthenticated_access` or `allow_nameless_access`.
#
# A Session row is created per signed-in browser and its id is kept in a
# permanent (20 year) signed cookie, so people rarely sign in again.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    before_action :require_name
    helper_method :authenticated?, :current_user
  end

  class_methods do
    def allow_unauthenticated_access(**)
      skip_before_action(:require_authentication, **)
      skip_before_action(:require_name, **)
    end

    # Pages anyone can open, such as a Hauler's page, which show more to
    # someone signed in. A signed-in person still has to give their name.
    def allow_signed_out_access(**)
      skip_before_action(:require_authentication, **)
      prepend_before_action(:resume_session, **)
    end

    def allow_nameless_access(**)
      skip_before_action(:require_name, **)
    end
  end

  private

  def authenticated?
    resume_session.present?
  end

  def current_user
    Current.user
  end

  def require_authentication
    resume_session || request_authentication
  end

  def require_name
    redirect_to edit_profile_path if current_user&.needs_name?
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  def find_session_by_cookie
    Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
  end

  def request_authentication
    session[:return_to_after_authenticating] = request.url if request.get?
    redirect_to new_session_path
  end

  def after_authentication_url
    session.delete(:return_to_after_authenticating) || root_url
  end

  def start_new_session_for(user)
    user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
      Current.session = session
      cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
    end
  end

  def terminate_session
    Current.session&.destroy
    cookies.delete(:session_id)
  end
end
