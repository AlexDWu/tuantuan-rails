# frozen_string_literal: true

# Asks Policy before acting. Something a person isn't allowed to touch looks
# the same as something that doesn't exist, a 404, so links don't leak.
#
#   authorize! :manage_hauls?, @haul.hauler
#
# Views can ask too: `allowed_to?(:manage_hauls?, hauler)`.
module Authorization
  extend ActiveSupport::Concern

  class NotAllowed < StandardError; end

  included do
    helper_method :allowed_to?
    rescue_from NotAllowed, with: :render_not_found
  end

  private

  def allowed_to?(permission, record)
    Policy.new(current_user).public_send(permission, record)
  end

  def authorize!(permission, record)
    raise NotAllowed unless allowed_to?(permission, record)
  end

  def render_not_found
    render file: Rails.public_path.join('404.html'), status: :not_found, layout: false
  end
end
