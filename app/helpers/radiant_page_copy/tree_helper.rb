module RadiantPageCopy
  module TreeHelper
    # The page tree's links to the Copy screen and to Radiant's Move screen,
    # which nothing else links to. The home page can't be moved.
    def copy_and_move_links(page)
      links = [link_to(t("radiant_page_copy.copy"), copy_admin_page_path(page), class: "action", title: t("radiant_page_copy.copy_page"))]
      links << link_to(t("radiant_page_copy.move"), move_admin_page_path(page), class: "action", title: t("move_page")) if page.parent_id
      safe_join(links, " ")
    end
  end
end
