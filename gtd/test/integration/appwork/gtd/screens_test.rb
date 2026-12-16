require "test_helper"

# Every screen renders in the host's shell, with gtd's tabs, and shows only the owner's records
class Appwork::Gtd::ScreensTest < ActionDispatch::IntegrationTest
  setup do
    @ada = create(:person, name: "Ada")
    @context = create(:appwork_gtd_context, owner: @ada, name: "@calls")
    @project = create(:appwork_gtd_project, owner: @ada, name: "Website")
    @item = create(:appwork_gtd_action, owner: @ada, title: "Idea")
    @next_action = create(:appwork_gtd_action, owner: @ada, status: :next, title: "Call the bank", context: @context, project: @project)
  end

  def page = Nokogiri::HTML(response.body)

  test "asks a signed-out visitor to sign in (401), with no GTD menu item" do
    get "/gtd"

    assert_response :unauthorized
    assert page.at("[data-shell=brand]")
    assert page.at("[data-sign-in-required]") # partitia-ui's card, through partitia-support's require_principal
    assert_nil page.at("[data-sign-in-required] a") # the app gives no sign-in path
    assert_nil page.at("a[data-shell-nav=gtd]")
  end

  test "links the app's sign-in (Partitia::Support.sign_in_path) when signed out" do
    Partitia::Support.sign_in_path = ->(_controller) { "/auth/login" }
    get "/gtd"

    assert_equal "/auth/login", page.at("[data-sign-in-required] a")["href"]
  ensure
    Partitia::Support.sign_in_path = nil
  end

  test "signed in: renders every screen" do
    sign_in @ada

    [ "/gtd", "/gtd/inbox", "/gtd/next", "/gtd/waiting", "/gtd/someday", "/gtd/done", "/gtd/projects",
      "/gtd/projects/#{@project.id}", "/gtd/projects/new", "/gtd/projects/#{@project.id}/edit", "/gtd/contexts",
      "/gtd/review", "/gtd/actions/#{@item.id}", "/gtd/actions/#{@next_action.id}", "/gtd/actions/#{@next_action.id}/edit" ].each do |path|
      get path

      assert_equal 200, response.status, "#{path}: #{response.status}"
      assert page.at("[data-gtd=sections]"), path
    end
  end

  test "signed in: shows the inbox with its count on the tab and the capture box" do
    sign_in @ada

    get "/gtd"

    assert_equal "page", page.at("a[data-shell-nav=gtd]")["aria-current"]
    assert_equal "1", page.at("[data-gtd=inbox-count]").text
    assert page.at("form#capture")
    assert_includes page.css("[data-gtd=actions] li").map(&:text).join, "Idea"
  end

  test "signed in: groups next actions by context" do
    sign_in @ada

    get "/gtd/next"

    group = page.at("[data-gtd-context='#{@context.id}']").text

    [ "@calls", "Call the bank", "Website" ].each { |text| assert_includes group, text }
  end

  test "signed in: offers the clarify outcomes on an inbox item" do
    sign_in @ada

    get "/gtd/actions/#{@item.id}"

    assert_equal %w[next waiting done project someday trash], page.css("[data-gtd-clarify]").map { |b| b["data-gtd-clarify"] }
  end

  test "signed in: flags a stalled project" do
    sign_in @ada
    stalled = create(:appwork_gtd_project, owner: @ada, name: "Taxes")

    get "/gtd/projects"

    assert page.at("#project_#{stalled.id} [data-gtd=stalled]")
    assert_nil page.at("#project_#{@project.id} [data-gtd=stalled]")
  end

  test "signed in: never shows or finds another owner's records" do
    sign_in @ada
    theirs = create(:appwork_gtd_action, title: "Grace's secret")

    get "/gtd"

    refute_includes page.text, "Grace's secret"

    get "/gtd/actions/#{theirs.id}"

    assert_response :not_found
  end
end
