# frozen_string_literal: true

class Hauler
  # A link name a Hauler used to have. Its old link redirects to the current one.
  class FormerLinkName < ApplicationRecord
    belongs_to :hauler
  end
end
