require "test_helper"

# The dummy's default seed set (test/dummy/db/seeds/default) loads through crm's seed schema
# (db/seed_schema.yml), and a second load changes nothing (Partitia::Support::Seeds). In the
# tenanted run it loads into the current tenant.
class Appwork::Crm::DefaultSeedSetTest < ActiveSupport::TestCase
  SET = Rails.root.join("db/seeds/default")

  test "loads the default seed set, and again without a change" do
    first = Partitia::Support::Seeds.load(SET)
    again = Partitia::Support::Seeds.load(SET)

    loaded = first.tenants[nil].transform_values { |counts| counts.values.sum }

    assert_predicate first.tenants[nil].values.sum { |counts| counts[:created] }, :positive?
    assert_equal loaded, again.tenants[nil].transform_values { |counts| counts[:unchanged] }
  end

  test "crm's schema is found through the engine contract" do
    files = Partitia::Support::Seeds.schemas.flat_map(&:entries).map(&:file)

    assert_includes files, "people" # the dummy host's
    assert files.any? { |file| file.start_with?("crm/") }
  end
end

class Appwork::Crm::DefaultSeedSetRecordsTest < ActiveSupport::TestCase
  test "labels resolve across files, rows save as their _actor, factories.rb tops up" do
    2.times { Partitia::Support::Seeds.load(Rails.root.join("db/seeds/default")) }
    rob = Appwork::Crm::Contact.find_by!(email: "rob.hartley@example.com")
    deal = Appwork::Crm::Deal.find_by!(name: "Advanced Course", contact: rob)

    assert_equal %w[Zaki Zaki Proposal], [ deal.owner.name, deal.creator.name, deal.stage.name ]
    assert_equal 8, Appwork::Crm::Lead.where(source: "website").count
    assert_equal 5, Appwork::Crm::Stage.count
  end
end
