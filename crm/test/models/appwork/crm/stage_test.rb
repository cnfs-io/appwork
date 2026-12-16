require "test_helper"

class Appwork::Crm::StageTest < ActiveSupport::TestCase
  def names = Appwork::Crm::Stage.ordered.map(&:name)

  test ".seed_defaults! makes the default pipeline once, and nothing when there are stages" do
    Appwork::Crm::Stage.delete_all

    assert_equal %w[Qualification Proposal Negotiation Won Lost], Appwork::Crm::Stage.seed_defaults!.map(&:name)
    assert_equal %w[open open open won lost], Appwork::Crm::Stage.ordered.map(&:kind)
    assert_equal [], Appwork::Crm::Stage.seed_defaults!
    assert_equal 5, Appwork::Crm::Stage.count
  end

  test ".seed_defaults! leaves an app's own pipeline alone" do
    Appwork::Crm::Stage.delete_all
    create(:appwork_crm_stage, name: "Lead in")

    Appwork::Crm::Stage.seed_defaults!

    assert_equal [ "Lead in" ], names
  end

  test "needs a name, unique whatever its case, and a known kind" do
    refute_predicate build(:appwork_crm_stage, name: ""), :valid?
    refute_predicate build(:appwork_crm_stage, name: "proposal"), :valid?
    bogus = assert_nothing_raised { build(:appwork_crm_stage, kind: "bogus") }
    refute_predicate bogus, :valid?
  end

  test "goes at the end of the pipeline" do
    assert_equal 6, create(:appwork_crm_stage, name: "Churned").position
    assert_equal "Churned", names.last
  end

  test "moves up and down, and not past either end" do
    stage(:won).move!(:up)

    assert_equal %w[Qualification Proposal Won Negotiation Lost], names
    assert_equal [ 1, 2, 3, 4, 5 ], Appwork::Crm::Stage.ordered.map(&:position)

    assert_same false, stage(:qualification).move!(:up)
    assert_same false, stage(:lost).move!(:down)
  end

  test "keeps an open stage and a won stage" do
    %i[qualification proposal].each { |name| stage(name).update!(kind: :lost) }

    negotiation = stage(:negotiation)

    assert_same false, negotiation.update(kind: :won)
    assert_includes negotiation.errors.full_messages.to_sentence, "only open stage"

    won = stage(:won)

    assert_same false, won.destroy
    assert_includes won.errors.full_messages.to_sentence, "Won is the only won stage"
    assert stage(:lost).destroy
  end

  test "refuses to delete a stage a deal is at, saying why" do
    create(:appwork_crm_deal, stage: stage(:proposal))

    proposal = stage(:proposal)

    assert_same false, proposal.destroy
    assert_equal [ "Proposal has 1 deal; move it to another stage first." ], proposal.errors.full_messages
    assert Appwork::Crm::Stage.exists?(proposal.id)
  end

  test "has a name once, whatever its case, in the database too" do
    assert_raises(ActiveRecord::RecordNotUnique) do
      Appwork::Crm::Stage.insert_all!([ { name: "PROPOSAL", position: 99, kind: 0, created_at: Time.current, updated_at: Time.current } ])
    end
  end
end
