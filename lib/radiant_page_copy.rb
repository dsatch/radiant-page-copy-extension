require "active_support"
require "active_support/core_ext/module/attribute_accessors"
require "radiant_page_copy/version"
require "radiant_page_copy/copier"
require "radiant_page_copy/engine"

module RadiantPageCopy
  # Blocks called after each page is copied, with the original page and its
  # copy. Other extensions use this to copy records of their own that hang off
  # a page, such as attachments or page relations. Columns other extensions add
  # to the pages table are copied automatically and need no callback.
  #
  #   RadiantPageCopy.after_copy do |original, copy|
  #     original.attachments.each { |a| copy.attachments.create!(a.attributes.except("id", "page_id")) }
  #   end
  mattr_accessor :after_copy_callbacks, default: []

  def self.after_copy(&block)
    raise ArgumentError, "after_copy needs a block" unless block
    after_copy_callbacks << block
  end
end
