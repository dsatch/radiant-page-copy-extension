require "test_helper"

class CopyScreenTest < ActionDispatch::IntegrationTest
  setup do
    @home = page("Home")
    @about = page("About", parent: @home, body: "All about us")
    @team = page("Team", parent: @about)
    @alice = page("Alice", parent: @team)
    @news = page("News", parent: @home)
  end

  def copy(page, **params)
    post "/admin/pages/#{page.id}/copy", params: { parent_id: @news.id, status_id: "" }.merge(params)
  end

  test "only for those signed in to the admin" do
    get "/admin/pages/#{@about.id}/copy"
    assert_redirected_to "/admin/login"
    assert_no_difference(-> { Page.count }) { copy(@about) }
  end

  test "the page tree links to Copy, and to Radiant's Move for all but the home page" do
    admin_sign_in
    get "/admin/pages"
    assert_select "th", "Copy or move"
    assert_select "tr#page_#{@home.id} td.copy a", 1
    assert_select "tr#page_#{@about.id} td.copy a[href=?]", "/admin/pages/#{@about.id}/copy", "Copy"
    assert_select "tr#page_#{@about.id} td.copy a[href=?]", "/admin/pages/#{@about.id}/move", "Move"
    get "/admin/pages/#{@about.id}/remove"
    assert_select "td.copy", 0
  end

  test "the screen offers every page, with the page's own parent chosen" do
    admin_sign_in
    get "/admin/pages/#{@about.id}/copy"
    assert_response :success
    assert_equal ["Home", "\u00a0\u00a0About", "\u00a0\u00a0\u00a0\u00a0Team", "\u00a0\u00a0\u00a0\u00a0\u00a0\u00a0Alice", "\u00a0\u00a0News"],
                 css_select("select[name=parent_id] option").map(&:text)
    assert_select "select[name=parent_id] option[selected]", "Home"
    assert_select "input[type=radio][name=scope][value=page][checked]"
    assert_select "select[name=status_id] option:first-child", "Use the same status"
    get "/admin/pages/#{@alice.id}/copy"
    assert_select "input[name=scope]", 0, "nothing to choose for a page with none below it"
  end

  test "copying the page, with its children, or everything under it" do
    user = admin_sign_in && User.find_by!(login: "admin")
    { "page" => 1, "children" => 2, "tree" => 3 }.each do |scope, count|
      assert_difference(-> { Page.count }, count) { copy(@about, scope:) }
      assert_redirected_to "/admin/pages"
    end
    copies = Page.where(parent_id: @news.id).order(:position)
    assert_equal ["About", "About Copy 1", "About Copy 2"], copies.map(&:title)
    assert_equal user.id, copies.first.created_by_id
    follow_redirect!
    assert_includes response.body, "Copies of “About” and everything under it were created under “News”. The top one is called “About Copy 2”."
    assert_select "tr#page_#{copies.last.id}", 1, "the tree is open at the copy"
  end

  test "as drafts" do
    admin_sign_in
    copy(@about, status_id: "1", scope: "children")
    copy = Page.find_by!(parent_id: @news.id)
    assert_equal [1, 1], [copy.status_id, copy.children.sole.status_id]
  end

  test "nothing is copied without a parent, or to one that doesn't take that type" do
    admin_sign_in
    assert_no_difference(-> { Page.count }) { copy(@about, parent_id: "0") }
    assert_response :unprocessable_entity
    assert_includes response.body, "Choose a page to put the copy under."
    @news.update_columns(allowed_children_cache: "FileNotFoundPage")
    assert_no_difference(-> { Page.count }) { copy(@about, scope: "tree") }
    assert_response :unprocessable_entity
    assert_select "input[value=tree][checked]"
    assert_select "select[name=parent_id] option[selected]", /News/
  end

  test "titles are shown as typed" do
    @about.update!(title: "<b>Trees</b>")
    admin_sign_in
    get "/admin/pages/#{@about.id}/copy"
    assert_no_match "<b>Trees</b>", response.body
    copy(@about)
    follow_redirect!
    assert_no_match "<b>Trees</b>", response.body
  end
end
