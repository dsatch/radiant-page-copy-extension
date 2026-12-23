# Page Copy

Copies pages in [Radiant CMS](https://github.com/radiant/radiant): a page on its
own, with its children, or with everything under it, to any place in the page
tree. This is the copying half of
[copy_move](https://github.com/jomz/radiant-copy-move), by Andrea Franz, for
Radiant on Rails 8, as the gem `radiant_page_copy`. Moving is part of Radiant now.

    gem "radiant_page_copy", github: "dsatch/radiant-page-copy-extension", branch: "rails8"

It has no tables or settings.

## Using it

The page tree has a "Copy or move" column. Move opens Radiant's own Move page.
Copy asks what to copy, the page to put it under, and the status of the copies
(the same as the originals unless you choose another).

## How copies are made

- **Attributes:** every column of the page, including those other extensions add
  (such as the scheduler's dates, and the group a page belongs to).
- **Parts and fields:** with their content and filters. A part with no filter
  keeps none, rather than taking the site's default.
- **Reader groups, assets and related pages,** when those extensions are
  installed. A copy of a page for some reader groups is for the same groups. A
  limit that comes from a page above isn't copied: under another page, that
  page's limits apply, as they do when a page is moved.
- **Names:** the slug, title and breadcrumb stay if the slug is free under the
  new parent. Otherwise the top page's are numbered: `about-copy-1`, "About Copy
  1", within Radiant's length limits.
- **Status:** draft and reviewed copies lose the original's publish date, so they
  don't go live with an old date later.
- **Order:** the copy goes last among its new siblings, and the pages inside it
  keep their order.
- **All or nothing:** if one copy can't be saved, none are.

With the page permissions extension
(`radiant_page_reader_group_permissions`), a user limited to their group's pages
can copy only those, to only those.

## From code

```ruby
page.copy_to(parent)                                   # the page only
page.copy_to(parent, scope: :children)                 # and its children
page.copy_to(parent, scope: :tree)                     # and everything under it
page.copy_to(parent, status_id: 1, user: current_user) # every copy as a draft, by this user
```

An extension that keeps its own records about a page can copy them too. The block
runs after each page is copied:

```ruby
RadiantPageCopy.after_copy do |original, copy|
  original.notes.each { |note| copy.notes.create!(text: note.text) }
end
```

## Changes from copy_move

- One Copy screen, in place of three menu items.
- Copying a branch into itself copies it once. It used to go on forever.
- Reader groups are copied.
- Assets and related pages are always copied. The settings
  `copy_move.copy_page_attachments` and `copy_move.copy_page_relations` decided
  it before.
- The list of places to copy to has every page, as Radiant's Move does. The
  setting `copy_move.exclude_archive_children` and the page field
  `exclude_children_from_copy_move_target` aren't used.

## Tests

    bundle install
    bundle exec rake

## Licence

MIT. See [LICENSE](LICENSE).
