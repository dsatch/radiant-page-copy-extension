module RadiantPageCopy
  # Include in Radiant's Page model:
  #
  #   Page.include RadiantPageCopy::Copyable
  #
  # then copy a page to a new parent:
  #
  #   page.copy_to(parent)                          # the page only
  #   page.copy_to(parent, scope: :children)        # the page and its immediate children
  #   page.copy_to(parent, scope: :tree)            # the page and everything under it
  #   page.copy_to(parent, status_id: 1, user: me)  # every copy as a draft, stamped as mine
  #
  # Returns the new top page. Nothing is saved if any copy fails.
  module Copyable
    extend ActiveSupport::Concern

    def copy_to(parent, scope: :page, status_id: nil, user: nil)
      Copier.new(self, parent: parent, scope: scope, status_id: status_id, user: user).call
    end
  end
end
