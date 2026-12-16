require "rails_helper"

RSpec.describe Appwork::Crm::Stage do
  def names = described_class.ordered.map(&:name)

  describe ".seed_defaults!" do
    it "makes the default pipeline once, and nothing when there are stages" do
      described_class.delete_all

      expect(described_class.seed_defaults!.map(&:name)).to eq(%w[Qualification Proposal Negotiation Won Lost])
      expect(described_class.ordered.map(&:kind)).to eq(%w[open open open won lost])
      expect(described_class.seed_defaults!).to eq([])
      expect(described_class.count).to eq(5)
    end

    it "leaves an app's own pipeline alone" do
      described_class.delete_all
      create(:appwork_crm_stage, name: "Lead in")

      described_class.seed_defaults!

      expect(names).to eq([ "Lead in" ])
    end
  end

  it "needs a name, unique whatever its case, and a known kind" do
    expect(build(:appwork_crm_stage, name: "")).not_to be_valid
    expect(build(:appwork_crm_stage, name: "proposal")).not_to be_valid
    expect { build(:appwork_crm_stage, kind: "bogus") }.not_to raise_error
    expect(build(:appwork_crm_stage, kind: "bogus")).not_to be_valid
  end

  it "goes at the end of the pipeline" do
    expect(create(:appwork_crm_stage, name: "Churned").position).to eq(6)
    expect(names.last).to eq("Churned")
  end

  it "moves up and down, and not past either end" do
    stage(:won).move!(:up)
    expect(names).to eq(%w[Qualification Proposal Won Negotiation Lost])
    expect(described_class.ordered.map(&:position)).to eq([ 1, 2, 3, 4, 5 ])

    expect(stage(:qualification).move!(:up)).to be(false)
    expect(stage(:lost).move!(:down)).to be(false)
  end

  it "keeps an open stage and a won stage" do
    %i[qualification proposal].each { |name| stage(name).update!(kind: :lost) }

    negotiation = stage(:negotiation)
    expect(negotiation.update(kind: :won)).to be(false)
    expect(negotiation.errors.full_messages.to_sentence).to include("only open stage")

    won = stage(:won)
    expect(won.destroy).to be(false)
    expect(won.errors.full_messages.to_sentence).to include("Won is the only won stage")
    expect(stage(:lost).destroy).to be_truthy
  end

  it "refuses to delete a stage a deal is at, saying why" do
    create(:appwork_crm_deal, stage: stage(:proposal))

    proposal = stage(:proposal)
    expect(proposal.destroy).to be(false)
    expect(proposal.errors.full_messages).to eq([ "Proposal has 1 deal; move it to another stage first." ])
    expect(described_class.exists?(proposal.id)).to be(true)
  end

  it "has a name once, whatever its case, in the database too" do
    expect { described_class.insert_all!([ { name: "PROPOSAL", position: 99, kind: 0, created_at: Time.current, updated_at: Time.current } ]) }
      .to raise_error(ActiveRecord::RecordNotUnique)
  end
end
