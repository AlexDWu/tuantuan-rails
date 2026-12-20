# frozen_string_literal: true

# Per-request state: the Session (and so the User) behind this request.
class Current < ActiveSupport::CurrentAttributes
  attribute :session
  delegate :user, to: :session, allow_nil: true
end
