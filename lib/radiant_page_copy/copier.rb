module RadiantPageCopy
  # Copies a page, a page and its immediate children, or a whole branch to a
  # new parent, along with each page's parts and fields.
  #
  # The pages to copy are read before anything is written, so copying a branch
  # into one of its own descendants copies the original branch exactly once.
  # All copies are saved in one transaction.
  class Copier
    SCOPES = { page: 0, children: 1, tree: Float::INFINITY }.freeze

    # Radiant's fixed status ids. Copies with a status below Scheduled (Draft,
    # Reviewed) lose their publish date, so they don't go live with the
    # original's old date when they are published later.
    SCHEDULED_STATUS_ID = 90

    PAGE_ATTRIBUTES_NOT_COPIED = %w[
      id parent_id position lock_version created_at updated_at created_by_id updated_by_id
    ].freeze
    RECORD_ATTRIBUTES_NOT_COPIED = %w[id page_id created_at updated_at].freeze

    SLUG_LIMIT       = 100
    TITLE_LIMIT      = 255
    BREADCRUMB_LIMIT = 160

    attr_reader :copies

    def initialize(page, parent:, scope: :page, status_id: nil, user: nil)
      @page      = page
      @parent    = parent
      @scope     = scope.to_sym
      @status_id = status_id.presence&.to_i
      @user      = user
      @copies    = []
    end

    def call
      validate!
      plan = snapshot(@page, SCOPES.fetch(@scope))
      @page.class.base_class.transaction { copy(plan, @parent, top: true) }
    end

    private
      def validate!
        raise ArgumentError, "scope must be one of #{SCOPES.keys.join(', ')}" unless SCOPES.key?(@scope)
        raise ArgumentError, "a parent page is required" if @parent.nil?
        raise ArgumentError, "the parent page must be saved first" unless @parent.persisted?
        raise ArgumentError, "the page to copy must be saved first" unless @page.persisted?
      end

      # [page, [[child, [...]], ...]] down to the given depth, read up front.
      def snapshot(page, depth)
        children = depth.positive? ? ordered_children(page).map { |child| snapshot(child, depth - 1) } : []
        [ page, children ]
      end

      def ordered_children(page)
        children = page.children.to_a
        children = children.sort_by { |child| [ child.position.to_i, child.id ] } if page.has_attribute?(:position)
        children
      end

      def copy(plan, parent, top: false, index: nil)
        original, children = plan

        page = original.class.new
        page.assign_attributes(original.attributes.except(*PAGE_ATTRIBUTES_NOT_COPIED))
        page.parent_id = parent.id
        rename_to_fit(page, original, parent) if top
        apply_status(page)
        apply_position(page, parent, index)
        apply_user(page)
        copy_records(original.parts, page.parts)
        copy_records(original.fields, page.fields)
        page.save!

        RadiantPageCopy.after_copy_callbacks.each { |callback| callback.call(original, page) }
        @copies << page

        children.each_with_index { |child, i| copy(child, page, index: i) }
        page
      end

      # Keep the slug, title and breadcrumb when the slug is free under the new
      # parent. Otherwise number them: "about-copy-1", "About Copy 1".
      def rename_to_fit(page, original, parent)
        base  = original.slug == "/" ? original.title.to_s.parameterize.presence || "home" : original.slug
        taken = page.class.base_class.where(parent_id: parent.id).pluck(:slug).to_set
        page.slug = base
        return unless taken.include?(base)

        number = (1..).find { |n| !taken.include?(with_suffix(base, "-copy-#{n}", SLUG_LIMIT)) }
        page.slug       = with_suffix(base, "-copy-#{number}", SLUG_LIMIT)
        page.title      = with_suffix(original.title.to_s, " Copy #{number}", TITLE_LIMIT)
        page.breadcrumb = with_suffix(original.breadcrumb.to_s, " Copy #{number}", BREADCRUMB_LIMIT)
      end

      def with_suffix(text, suffix, limit)
        text.first(limit - suffix.length) + suffix
      end

      def apply_status(page)
        page.status_id = @status_id if @status_id
        page.published_at = nil if page.status_id.to_i < SCHEDULED_STATUS_ID
      end

      # A copied branch goes last among the new parent's children; pages inside
      # it keep their original order.
      def apply_position(page, parent, index)
        return unless page.has_attribute?(:position)

        page.position = index || (page.class.base_class.where(parent_id: parent.id).maximum(:position).to_i + 1)
      end

      def apply_user(page)
        return unless @user

        page.created_by_id = @user.id if page.has_attribute?(:created_by_id)
        page.updated_by_id = @user.id if page.has_attribute?(:updated_by_id)
      end

      # Build copies of parts or fields on the new page. A part's kind, if it
      # has one, is settled as it's built. The attributes are assigned again
      # after, so after_initialize defaults (such as a part's default filter)
      # don't replace the original's values.
      def copy_records(originals, association)
        originals.each do |record|
          attributes = record.attributes.except(*RECORD_ATTRIBUTES_NOT_COPIED)
          association.build(attributes).assign_attributes(attributes)
        end
      end
  end
end
