# Stands in for records another extension hangs off a page (clipped's
# attachments, relations), which only copy through RadiantPageCopy.after_copy.
class PageAttachment < ApplicationRecord
  belongs_to :page
end
