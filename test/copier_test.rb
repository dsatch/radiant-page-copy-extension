require "test_helper"

class CopierTest < ActiveSupport::TestCase
  # home
  # ├── about            (parts, fields, published)
  # │   ├── team
  # │   │   └── alice
  # │   └── history      (after team, though its title sorts first)
  # ├── news             (ArchivePage)
  # │   └── old-post
  # └── products         (draft)
  class ::ArchivePage < Page
  end

  setup do
    travel_to Time.zone.local(2026, 6, 15, 12)
    home = page("Home", published_at: Time.zone.local(2020, 1, 1))
    about = page("About", parent: home, published_at: Time.zone.local(2020, 2, 1))
    about.update!(breadcrumb: "About us", layout_id: 3)
    about.parts.create!(name: "body", filter_id: "Textile", content: "<r:children:each><r:link /></r:children:each>")
    about.parts.create!(name: "extended", content: "Unfiltered extra text").update_columns(filter_id: nil)
    about.fields.create!(name: "Keywords", content: "trees")
    about.fields.create!(name: "Description", content: "All about us")
    team = page("Team", parent: about, body: "Our team")
    alice = page("Alice", parent: team)
    history = page("History", parent: about)
    news = page("News", parent: home, class_name: "ArchivePage")
    @pages = { home:, about:, team:, alice:, history:, news:, old_post: page("Old post", parent: news),
               products: page("Products", parent: home, status: 1) }.transform_values { Page.find(_1.id) }
    @editor = User.create!(name: "Editor", login: "editor", password: "Rimu-2026", password_confirmation: "Rimu-2026")
  end

  teardown { RadiantPageCopy.after_copy_callbacks.clear }

  def pages(name) = @pages.fetch(name)
  test "copies only the page by default, with its attributes, parts and fields" do
    copy = pages(:about).copy_to(pages(:news))

    assert_equal pages(:news), copy.parent
    assert_equal %w[About about About\ us], [ copy.title, copy.slug, copy.breadcrumb ]
    assert_equal 3, copy.layout_id
    assert_equal pages(:about).published_at, copy.published_at
    assert_empty copy.children
    assert_equal [ [ "body", "Textile", "<r:children:each><r:link /></r:children:each>" ],
                   [ "extended", nil, "Unfiltered extra text" ] ],
                 copy.parts.map { [ _1.name, _1.filter_id, _1.content ] }
    assert_equal pages(:about).fields.map { [ _1.name, _1.content ] }, copy.fields.map { [ _1.name, _1.content ] }
    assert_equal 2, copy.fields.size
  end

  test "keeps a part's empty filter instead of taking the default filter" do
    copy = pages(:about).copy_to(pages(:news))

    assert_nil copy.parts.find_by(name: "extended").filter_id
  end

  test "children scope copies the page and its immediate children only" do
    copy = pages(:about).copy_to(pages(:news), scope: :children)

    assert_equal %w[team history], copy.children.sort_by(&:position).map(&:slug)
    assert_empty copy.children.find_by(slug: "team").children
  end

  test "tree scope copies the whole branch with its structure" do
    copier = RadiantPageCopy::Copier.new(pages(:about), parent: pages(:news), scope: :tree)
    copy = copier.call

    assert_equal 4, copier.copies.size
    team = copy.children.find_by(slug: "team")
    assert_equal %w[alice], team.children.map(&:slug)
    assert_equal [ "Our team" ], team.parts.map(&:content)
  end

  test "pages inside a copied branch keep their original order" do
    copy = pages(:about).copy_to(pages(:news), scope: :children)

    assert_equal [ [ "team", 1 ], [ "history", 2 ] ], copy.children.sort_by(&:position).map { [ _1.slug, _1.position ] }
  end

  test "the copied page goes last among its new siblings" do
    copy = pages(:about).copy_to(pages(:home))

    assert_equal 4, copy.reload.position
  end

  test "keeps the slug when it is free under the new parent" do
    copy = pages(:team).copy_to(pages(:home))

    assert_equal %w[Team team Team], [ copy.title, copy.slug, copy.breadcrumb ]
  end

  test "numbers the slug, title and breadcrumb when the slug is taken" do
    first  = pages(:about).copy_to(pages(:home))
    second = pages(:about).copy_to(pages(:home))

    assert_equal [ "About Copy 1", "about-copy-1", "About us Copy 1" ], [ first.title, first.slug, first.breadcrumb ]
    assert_equal "about-copy-2", second.slug
  end

  test "only the top page is renamed" do
    copy = pages(:about).copy_to(pages(:home), scope: :tree)

    assert_equal "about-copy-1", copy.slug
    assert_equal %w[history team], copy.children.map(&:slug).sort
  end

  test "numbered names stay within Radiant's length limits" do
    long = pages(:home).children.create!(title: "T" * 255, slug: "s" * 100, breadcrumb: "b" * 160, status_id: 1)

    copy = long.copy_to(pages(:home))

    assert copy.valid?
    assert_equal [ 255, 100, 160 ], [ copy.title.length, copy.slug.length, copy.breadcrumb.length ]
    assert copy.slug.end_with?("-copy-1")
  end

  test "copying the home page gives it a slug made from its title" do
    copy = pages(:home).copy_to(pages(:products))

    assert_equal "home", copy.slug
  end

  test "copying a branch into its own descendant copies the original branch once" do
    copier = RadiantPageCopy::Copier.new(pages(:about), parent: pages(:alice), scope: :tree)
    copy = copier.call

    assert_equal 4, copier.copies.size
    assert_equal pages(:alice), copy.parent
    assert_equal %w[alice], copy.children.find_by(slug: "team").children.map(&:slug)
  end

  test "keeps the page type" do
    copy = pages(:news).copy_to(pages(:products), scope: :tree)

    assert_instance_of ArchivePage, copy
    assert_equal "ArchivePage", copy.class_name
    assert_instance_of Page, copy.children.first
  end

  test "a status override applies to every copied page" do
    copy = pages(:about).copy_to(pages(:news), scope: :tree, status_id: 1)

    statuses = [ copy, *copy.children, *copy.children.flat_map(&:children) ].map(&:status_id).uniq
    assert_equal [ 1 ], statuses
  end

  test "draft and reviewed copies lose the original's publish date" do
    draft    = pages(:about).copy_to(pages(:news), status_id: 1)
    reviewed = pages(:team).copy_to(pages(:news), status_id: 50)

    assert_nil draft.published_at
    assert_nil reviewed.published_at
  end

  test "published and hidden copies keep the original's publish date" do
    published = pages(:about).copy_to(pages(:news))
    hidden    = pages(:team).copy_to(pages(:news), status_id: 101)

    assert_equal [ 100, pages(:about).published_at ], [ published.status_id, published.published_at ]
    assert_equal pages(:team).published_at, hidden.published_at
  end

  test "status ids given as strings, as from a form, are accepted" do
    copy = pages(:about).copy_to(pages(:news), status_id: "1")

    assert_equal 1, copy.status_id
  end

  test "stamps copies with the user who made them" do
    copy = pages(:about).copy_to(pages(:news), scope: :children, user: @editor)

    assert_equal [ @editor.id ], [ copy, *copy.children ].flat_map { [ _1.created_by_id, _1.updated_by_id ] }.uniq
  end

  test "copies get fresh ids, timestamps and lock versions" do
    pages(:about).update_columns(lock_version: 7, created_at: 1.year.ago)

    copy = pages(:about).copy_to(pages(:news))

    assert_not_equal pages(:about).id, copy.id
    assert_equal 0, copy.lock_version
    assert_equal Time.current, copy.created_at
  end

  test "leaves the original pages unchanged" do
    before = pages(:about).reload.attributes

    pages(:about).copy_to(pages(:home), scope: :tree, status_id: 1)

    assert_equal before, pages(:about).reload.attributes
    assert_equal 2, pages(:about).children.count
  end

  test "after_copy callbacks run for every copied page" do
    seen = []
    RadiantPageCopy.after_copy { |original, copy| seen << [ original.slug, copy.slug, copy.persisted? ] }

    pages(:about).copy_to(pages(:home), scope: :tree)

    assert_equal [ [ "about", "about-copy-1", true ], [ "team", "team", true ], [ "alice", "alice", true ], [ "history", "history", true ] ], seen
  end

  test "a copy is for the same reader groups, with the same assets and related pages" do
    group = RadiantReader::Group.create!(name: "Members")
    pages(:team).groups << group
    asset = RadiantClipped::Asset.new(title: "Leaf")
    asset.save!(validate: false)
    RadiantClipped::PageAttachment.create!(page: pages(:about), asset:, position: 3)
    pages(:about).related_pages << pages(:products)

    copy = pages(:about).copy_to(pages(:news), scope: :tree)

    assert_equal [ group ], copy.children.find_by(slug: "team").groups
    assert_empty copy.groups
    assert_equal [ [ asset.id, 3 ] ], copy.page_attachments.map { [ _1.asset_id, _1.position ] }
    assert_equal [ pages(:products) ], copy.related_pages.reload
    assert_equal [ pages(:about), copy ].map(&:id).sort, pages(:products).related_pages.reload.map(&:id).sort
    assert_equal [ 1, 1 ], [ pages(:about).page_attachments.reload.size, pages(:team).groups.reload.size ]
  end

  test "nothing is saved if any copy fails" do
    RadiantPageCopy.after_copy { |original, _copy| raise "attachment copy failed" if original == pages(:alice) }

    assert_no_difference -> { Page.count } do
      assert_raises(RuntimeError) { pages(:about).copy_to(pages(:news), scope: :tree) }
    end
  end

  test "rejects an unknown scope" do
    error = assert_raises(ArgumentError) { pages(:about).copy_to(pages(:news), scope: :everything) }
    assert_match "page, children, tree", error.message
  end

  test "requires a saved parent page" do
    assert_raises(ArgumentError) { pages(:about).copy_to(nil) }
    assert_raises(ArgumentError) { pages(:about).copy_to(Page.new) }
  end

  test "after_copy needs a block" do
    assert_raises(ArgumentError) { RadiantPageCopy.after_copy }
  end
end
