module RadiantPageCopy
  module Admin
    # The Copy screen, opened from the page tree. One screen takes the place
    # of the old extension's copy_page, copy_children and copy_tree.
    class CopiesController < ::ApplicationController
      before_action :load_page

      def new
        @scope, @parent_id = "page", @page.parent_id
      end

      def create
        @scope = Copier::SCOPES.key?(params[:scope].to_s.to_sym) ? params[:scope] : "page"
        @status_id = params[:status_id].presence if ::Status.selectable.any? { _1.id.to_s == params[:status_id] }
        parent = ::Page.find_by(id: params[:parent_id])
        @parent_id = parent&.id
        error = copy_error(parent)
        return refuse(error) if error

        copy = @page.copy_to(parent, scope: @scope, status_id: @status_id, user: current_user)
        show_in_tree(parent)
        flash[:notice] = t("radiant_page_copy.copied.#{@scope}", page: @page.title, copy: copy.title, parent: parent.title)
        redirect_to admin_pages_path, status: :see_other
      rescue ActiveRecord::RecordInvalid => e
        refuse(t("radiant_page_copy.failed", errors: e.record.errors.full_messages.to_sentence))
      end

      private

      def load_page
        @page = ::Page.find(params[:id])
      end

      # Where the page can go, as pages with their depth in the tree.
      # Extensions that limit who changes what can narrow it.
      def destinations
        @destinations ||= tree(::Page.where(parent_id: nil).order(:position, :id))
      end
      helper_method :destinations

      # Read in one go, as large sites have thousands of pages.
      def tree(tops)
        children = ::Page.where.not(parent_id: nil).order(:position, :id).group_by(&:parent_id)
        list = []
        add = lambda do |page, depth|
          next if page.try(:sheet?) # the sheets extension's, which the page tree leaves out too

          list << [page, depth]
          children.fetch(page.id, []).each { add.(_1, depth + 1) }
        end
        tops.each { add.(_1, 0) }
        list
      end

      def copy_error(parent)
        return t("radiant_page_copy.no_parent") if parent.nil?

        t("text.pages.move_not_allowed", parent: parent.title) unless child_allowed?(parent)
      end

      # Page types can limit what goes below them, as Radiant's Add Child
      # and Move do.
      def child_allowed?(parent)
        allowed = parent.allowed_children_cache.to_s.split(",")
        allowed.empty? || allowed.include?(@page.class_name.presence || "Page")
      end

      # Opens the new parent in the page tree, as Radiant does for a move.
      def show_in_tree(parent)
        rows = cookies[:expanded_rows].to_s.split(",").filter_map { Integer(_1, exception: false) } | [parent, *parent.ancestors].map(&:id)
        cookies[:expanded_rows] = { value: rows.join(","), path: admin_pages_path.delete_suffix("/pages"), same_site: :lax }
      end

      def refuse(message)
        flash.now[:error] = message
        render :new, status: :unprocessable_entity, formats: [:html]
      end
    end
  end
end
