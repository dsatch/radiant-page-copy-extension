require "active_support"
require "active_support/core_ext/module/attribute_accessors"
require "radiant_page_copy/version"
require "radiant_page_copy/copier"
require "radiant_page_copy/engine"

module RadiantPageCopy
  # Blocks called after each page is copied, with the original page and its
  # copy. Other extensions use this to copy records of their own that hang off
  # a page. Columns other extensions add to the pages table are copied anyway,
  # and so are the records in PageRecords.
  #
  #   RadiantPageCopy.after_copy do |original, copy|
  #     original.notes.each { |note| copy.notes.create!(text: note.text) }
  #   end
  mattr_accessor :after_copy_callbacks, default: []

  def self.after_copy(&block)
    raise ArgumentError, "after_copy needs a block" unless block
    after_copy_callbacks << block
  end
end
