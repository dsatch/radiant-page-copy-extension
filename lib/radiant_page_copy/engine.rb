require "radiant/extension"

module RadiantPageCopy
  class Engine < ::Rails::Engine
    include Radiant::Extension

    extension_name "Page Copy"
    description    "Copies a page, a page and its children, or a whole branch to another place in the page tree."
    version        RadiantPageCopy::VERSION
    url            "https://github.com/dsatch/radiant-page-copy-extension"

    initializer "radiant_page_copy.routes" do |app|
      app.routes.prepend do
        get  "admin/pages/:id/copy", to: "radiant_page_copy/admin/copies#new", as: :copy_admin_page
        post "admin/pages/:id/copy", to: "radiant_page_copy/admin/copies#create"
      end
    end

    # Where the extension reaches into Radiant: ::Page gains copy_to, and the
    # page tree a column with Copy and Move.
    config.to_prepare do
      ::Page.include(Copyable) unless ::Page < Copyable
      ::Admin::PagesController.helper(TreeHelper)
      RadiantPageCopy::Engine.add_admin_regions
    end

    VIEWS = "radiant_page_copy/admin/pages".freeze

    def self.add_admin_regions(admin = ::Radiant::AdminUI.instance)
      { sitemap_head: ["copy_column_header", "actions_column_header"], node: ["copy_column", "actions_column"] }.each do |region, (partial, after)|
        list = admin.page.index[region]
        admin.page.index.add(region, "#{VIEWS}/#{partial}", after:) unless list.include?("#{VIEWS}/#{partial}")
      end
    end
  end
end
