require "test_helper"

class Appwork::Gtd::ContextTest < ActiveSupport::TestCase
  test "is unique per owner, ignoring case; another owner may use the name" do
    ada = create(:person)
    create(:appwork_gtd_context, name: "@home", owner: ada)

    refute_predicate build(:appwork_gtd_context, name: "@HOME", owner: ada), :valid?
    assert_predicate build(:appwork_gtd_context, name: "@home"), :valid?
  end
end
