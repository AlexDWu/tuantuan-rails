# frozen_string_literal: true

module HaulsHelper
  # Sat, Dec 19, 6:00 PM
  def cutoff_time(time)
    time.strftime('%a, %b %-d, %-l:%M %p')
  end
end
