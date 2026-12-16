require "test_helper"

# Capture is rate limited (partitia-support's named limit). The dummy's cache store never
# counts, so its count is stubbed past the limit (controllers share the store).
class Appwork::Gtd::RateLimitsTest < ActionDispatch::IntegrationTest
  test "answers 429 to capture past it, and only to capture" do
    sign_in create(:person, name: "Ada")

    Appwork::Gtd::ActionsController.cache_store.stub(:increment, 10_000) do
      post "/gtd/actions", params: { gtd_action: { title: "Buy milk" } }

      assert_response :too_many_requests
      assert_equal 0, Appwork::Gtd::Action.count

      get "/gtd/inbox"

      assert_response :ok
    end
  end
end
