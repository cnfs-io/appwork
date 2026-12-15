require "rails_helper"

RSpec.describe Appwork::Crm::Task do
  let(:yann) { create(:person, name: "Yann") }
  let(:zaki) { create(:person, name: "Zaki") }

  # The appwork_crm.* events emitted while the block runs, as [name, payload]
  def events
    heard = []
    subscriber = ActiveSupport::Notifications.subscribe(/\Aappwork_crm\./) { |event| heard << [ event.name, event.payload ] }
    yield
    heard
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end

  it "needs a title; stands alone or is about a lead, contact, company or deal" do
    expect(described_class.new(title: "")).not_to be_valid
    expect(create(:appwork_crm_task, subject: nil)).to be_persisted
    %i[appwork_crm_lead appwork_crm_contact appwork_crm_company appwork_crm_deal].each do |factory|
      expect(create(:appwork_crm_task, subject: create(factory))).to be_persisted
    end
    expect(described_class.new(title: "x", subject: yann)).not_to be_valid
  end

  it "is for the request's actor unless given someone, and starts as todo" do
    task = Appwork::Crm::Current.set(actor: yann) { create(:appwork_crm_task) }
    expect(task).to have_attributes(assignee: yann, creator: yann, status: "todo")

    expect(Appwork::Crm::Current.set(actor: yann) { create(:appwork_crm_task, assignee: zaki) }.assignee).to eq(zaki)
  end

  it "refuses a status it does not have" do
    expect(described_class.new(title: "x", status: "someday")).not_to be_valid
  end

  it "stamps completed_at when done, keeps it while done, and clears it when reopened" do
    task = create(:appwork_crm_task)
    expect(task.completed_at).to be_nil

    task.in_progress!
    expect(task.completed_at).to be_nil

    task.done!
    stamped = task.completed_at
    expect(stamped).to be_present
    task.update!(title: "Renamed")
    expect(task.completed_at).to eq(stamped)

    task.todo!
    expect(task.completed_at).to be_nil
  end

  it "goes with the record it is about" do
    deal = create(:appwork_crm_deal)
    create(:appwork_crm_task, subject: deal)

    expect { deal.destroy! }.to change(described_class, :count).by(-1)
  end

  describe "scopes" do
    let(:today) { Date.new(2026, 12, 15) }

    it "sorts open tasks by when they are due, against the day given" do
      late = create(:appwork_crm_task, due_on: today - 1, assignee: yann)
      now = create(:appwork_crm_task, due_on: today, assignee: yann)
      soon = create(:appwork_crm_task, due_on: today + 3, assignee: yann)
      whenever = create(:appwork_crm_task, due_on: nil, assignee: yann)
      finished = create(:appwork_crm_task, due_on: today - 5, status: :done, assignee: yann)
      theirs = create(:appwork_crm_task, due_on: today - 1, assignee: zaki)

      expect(described_class.open).to contain_exactly(late, now, soon, whenever, theirs)
      expect(described_class.overdue(today)).to contain_exactly(late, theirs)
      expect(described_class.due_today(today)).to eq([ now ])
      expect(described_class.upcoming(today)).to eq([ soon ])
      expect(described_class.undated).to eq([ whenever ])
      expect(described_class.assigned_to(yann).open.by_due).to eq([ late, now, soon, whenever ])
      expect(described_class.recently_completed).to eq([ finished ])
    end
  end

  describe "events" do
    it "announces created, then completed (ids only, never the title or notes)" do
      deal = create(:appwork_crm_deal)
      task = nil
      heard = events do
        Appwork::Crm::Current.set(actor: yann) do
          task = create(:appwork_crm_task, title: "Send the contract", notes: "secret terms", subject: deal)
          task.update!(status: :done)
        end
      end

      expect(heard.map(&:first)).to eq(%w[appwork_crm.task.created appwork_crm.task.updated appwork_crm.task.completed])
      expect(heard.to_h["appwork_crm.task.completed"]).to eq(
        id: task.id, actor: yann.to_gid_param, subject_type: "Appwork::Crm::Deal", subject_id: deal.id, assignee: yann.to_gid_param
      )
      expect(heard.to_h["appwork_crm.task.updated"][:changed]).to contain_exactly("status", "completed_at")
      expect(heard.flat_map { |_, payload| payload.values }.join).not_to include("contract", "secret")
    end

    it "announces completed only on becoming done, also when made done" do
      task = create(:appwork_crm_task, status: :done)
      heard = events do
        task.update!(title: "Still done")
        task.todo!
        task.done!
      end

      expect(heard.map(&:first).count("appwork_crm.task.completed")).to eq(1)
      expect(events { create(:appwork_crm_task, status: :done) }.map(&:first)).to include("appwork_crm.task.completed")
    end
  end
end
