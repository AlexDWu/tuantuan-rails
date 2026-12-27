# frozen_string_literal: true

class Haul
  # A link name a Haul used to have. Its old link redirects to the current one.
  class FormerLinkName < ApplicationRecord
    belongs_to :haul
  end
end
