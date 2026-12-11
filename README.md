# Radiant page copy extension

Copies pages in [Radiant CMS](https://github.com/radiant/radiant) on Rails 8. You can copy a page on its own, with its immediate children, or with everything under it, to any parent page. Parts and fields are copied too.

It's based on the copy actions of the [copy_move extension](https://github.com/jomz/radiant-copy-move), originally by Andrea Franz. Moving pages isn't included, because [radiant/radiant#471](https://github.com/radiant/radiant/issues/471) proposes building moving and reordering into core Radiant.

**Status:** the copy logic and its tests are done. The admin screens (a Copy action in the page tree and its dialog) are not built yet. They wait until the Radiant 8 extension API settles ([radiant/radiant#467](https://github.com/radiant/radiant/issues/467)).

## Usage

Include the concern in Radiant's `Page` model:

```ruby
Page.include RadiantPageCopy::Copyable
```

Then:

```ruby
page.copy_to(parent)                                  # the page only
page.copy_to(parent, scope: :children)                # the page and its immediate children
page.copy_to(parent, scope: :tree)                    # the page and everything under it
page.copy_to(parent, status_id: 1, user: current_user) # every copy as a draft, stamped with the user
```

`copy_to` returns the new top page. All copies are saved in one transaction, so if any copy fails, nothing is saved.

## How copies are made

- **Attributes:** every column of the page is copied, including columns other extensions add to `pages` (such as the scheduler's dates) and the page type in `class_name`. The id, parent, position, lock version, timestamps and user stamps start fresh.
- **Parts and fields:** copied with their content and filters. A part with no filter keeps no filter, rather than taking the site's default.
- **Names:** if the slug is free under the new parent, the slug, title and breadcrumb are kept. Otherwise they're numbered: `about-copy-1`, "About Copy 1", within Radiant's length limits. Only the top page is renamed; pages inside a copied branch keep their slugs.
- **Status:** `status_id` sets the status of every copy. Draft and reviewed copies lose the original's publish date, so they don't go live with an old date when they're published later.
- **Order:** if pages have a `position` column (from #471, or reorder_children), the copy goes last among its new siblings, and pages inside a copied branch keep their order.
- **Copying into itself:** the pages to copy are read before anything is written, so copying a branch under one of its own descendants copies the original branch exactly once. (copy_move looped forever in this case.)

## Copying other extensions' records

Records that hang off a page in other tables, such as attachments or page relations, aren't copied automatically. An extension can add them with a callback, which runs after each page is copied:

```ruby
RadiantPageCopy.after_copy do |original, copy|
  original.attachments.each do |attachment|
    copy.attachments.create!(attachment.attributes.except("id", "page_id"))
  end
end
```

## Development

The tests run against a small dummy app whose `Page`, `PagePart` and `PageField` models mirror Radiant 8's (rails8 branch).

```bash
bundle install
bin/rails test
```

CI runs the tests on Ruby 3.3 and 3.4 with Rails 8.0 and 8.1.

## Licence

MIT. See [LICENSE](LICENSE).
