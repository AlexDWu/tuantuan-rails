# frozen_string_literal: true

# A record with a readable link name in its URL: a Hauler (/<hauler>) or a
# Haul (/<hauler>/<haul>), per ADR 0002. Renaming keeps the old name as a
# FormerLinkName, so links already shared in WeChat keep redirecting. Renaming
# back to a former name makes it current again.
#
#   Hauler.for_link_name!(name)  # current or former name; compare
#                                    # record.link_name to redirect
module LinkNamed
  extend ActiveSupport::Concern

  FORMAT = /\A[a-z0-9]+(-[a-z0-9]+)*\z/

  included do
    has_many :former_link_names, class_name: "#{name}::FormerLinkName", dependent: :delete_all

    normalizes :link_name, with: ->(link_name) { link_name.strip.downcase }

    validates :link_name, presence: true, length: { in: 2..30 },
                          format: { with: FORMAT, message: 'can only use letters, numbers and single hyphens' }
    validate :link_name_not_kept_by_another

    after_update :keep_former_link_name, if: :saved_change_to_link_name?
  end

  class_methods do
    def for_link_name(link_name)
      find_by(link_name:) || joins(:former_link_names).find_by(former_link_names: { link_name: })
    end

    def for_link_name!(link_name)
      for_link_name(link_name) or raise ActiveRecord::RecordNotFound
    end
  end

  private

  # Former link names of other records that a link name can't take, because
  # they still redirect there.
  def former_link_names_of_others
    raise NotImplementedError
  end

  def link_name_not_kept_by_another
    errors.add(:link_name, :taken) if former_link_names_of_others.exists?(link_name:)
  end

  def keep_former_link_name
    former_link_names.where(link_name:).delete_all
    former_link_names.find_or_create_by!(link_name: link_name_before_last_save)
  end
end
