# frozen_string_literal: true

# A signed-in browser. Its id lives in a permanent signed cookie (see the
# Authentication concern); deleting the row signs that browser out.
class Session < ApplicationRecord
  belongs_to :user
end
