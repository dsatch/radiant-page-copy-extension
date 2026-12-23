module RadiantPageCopy
  # Copies what other extensions keep about a page in their own tables, when
  # they're installed: the reader groups that may see it, its assets and its
  # related pages.
  module PageRecords
    module_function

    def copy(original, copy)
      # A copy of a members' page is for the same members.
      copy.groups = original.groups if association?(original, :permissions)
      copy_attachments(original, copy) if association?(original, :page_attachments)
      copy.related_pages = original.related_pages if association?(original, :related_pages)
    end

    def copy_attachments(original, copy)
      original.page_attachments.each { |attachment| copy.page_attachments.create!(attachment.attributes.except("id", "page_id", "created_at", "updated_at")) }
    end

    def association?(page, name) = !page.class.reflect_on_association(name).nil?
  end
end
