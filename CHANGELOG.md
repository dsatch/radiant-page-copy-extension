# Changelog

## 1.0.0 (unreleased)

- A Radiant extension, with Copy and Move in the page tree and a Copy screen.
- Reader groups, assets and related pages are copied.
- Tested with Radiant itself instead of a small stand-in.

## 0.1.0 (unreleased)

- Copy logic for Radiant 8, based on the copy actions of the copy_move extension:
  copy a page, a page and its immediate children, or a whole branch to a new parent,
  with parts and fields.
- Copying a branch into its own descendant now copies it once, instead of looping forever.
- Numbered slugs, titles and breadcrumbs stay within Radiant's length limits.
- Draft and reviewed copies drop the original's publish date.
- `RadiantPageCopy.after_copy` lets other extensions copy their own page records.
