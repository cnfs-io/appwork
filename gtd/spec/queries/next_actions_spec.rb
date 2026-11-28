require "rails_helper"

RSpec.describe Appwork::Gtd::NextActions do
  let(:ada) { create(:person) }

  it "groups the owner's next actions by context in order, those without one last" do
    home = create(:appwork_gtd_context, owner: ada, name: "@home", position: 2)
    calls = create(:appwork_gtd_context, owner: ada, name: "@calls", position: 1)
    create(:appwork_gtd_action, owner: ada, status: :next, context: home, title: "Tap")
    create(:appwork_gtd_action, owner: ada, status: :next, context: calls, title: "Bank")
    create(:appwork_gtd_action, owner: ada, status: :next, title: "Think")
    create(:appwork_gtd_action, owner: ada, status: :waiting, context: home)
    create(:appwork_gtd_action, status: :next) # someone else's

    groups = described_class.new(ada).groups

    expect(groups.map { |g| g.context&.name }).to eq([ "@calls", "@home", nil ])
    expect(groups.map { |g| g.actions.map(&:title) }).to eq([ [ "Bank" ], [ "Tap" ], [ "Think" ] ])
  end

  it "shows one context when asked" do
    home = create(:appwork_gtd_context, owner: ada)
    create(:appwork_gtd_action, owner: ada, status: :next, context: home)
    create(:appwork_gtd_action, owner: ada, status: :next)

    expect(described_class.new(ada, context_id: home.id).groups.map(&:context)).to eq([ home ])
  end
end
