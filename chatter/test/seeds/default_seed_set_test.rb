require "test_helper"

# The dummy's default seed set (test/dummy/db/seeds/default) loads through chatter's seed schema
# (db/seed_schema.yml), and a second load changes nothing (Partitia::Support::Seeds). In the
# tenanted run it loads into the current tenant.
class Appwork::Chatter::DefaultSeedSetTest < ActiveSupport::TestCase
  SET = Rails.root.join("db/seeds/default")

  test "loads the default seed set, and again without a change" do
    first = Partitia::Support::Seeds.load(SET)
    again = Partitia::Support::Seeds.load(SET)

    loaded = first.tenants[nil].transform_values { |counts| counts.values.sum }

    assert_predicate first.tenants[nil].values.sum { |counts| counts[:created] }, :positive?
    assert_equal loaded, again.tenants[nil].transform_values { |counts| counts[:unchanged] }
  end

  test "chatter's schema is found through the engine contract" do
    files = Partitia::Support::Seeds.schemas.flat_map(&:entries).map(&:file)

    assert_includes files, "people" # the dummy host's
    assert files.any? { |file| file.start_with?("chatter/") }
  end
end
