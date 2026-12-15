require "rails_helper"

RSpec.describe Appwork::Crm do
  after { described_class.current_owner = nil }

  Controller = Struct.new(:current_user)
  View = Struct.new(:controller)

  it "takes the owner from the host controller's current_user by default" do
    expect(described_class.owner_for(Controller.new(:yann))).to eq(:yann)
    expect(described_class.owner_for(View.new(Controller.new(:yann)))).to eq(:yann)
    expect(described_class.owner_for(Object.new)).to be_nil
  end

  it "takes the owner from the current_owner seam when set" do
    described_class.current_owner = ->(_controller) { :bob }

    expect(described_class.owner_for(Controller.new(:yann))).to eq(:bob)
  end

  it "labels any host model by name, else email" do
    expect(described_class.owner_label(Person.new(name: "Yann"))).to eq("Yann")
    expect(described_class.owner_label(Struct.new(:email).new("a@b.c"))).to eq("a@b.c")
    expect(described_class.owner_label(nil)).to be_nil
  end

  it "registers CRM in the shell's main menu, for signed-in users only" do
    item = Partitia::Support.navigation.items(:main, context: :default).find { |i| i.id == :crm }

    expect(item).to have_attributes(label: "appwork_crm.navigation.crm", icon: "users")
    expect(item.visible?(View.new(Controller.new(:yann)))).to be(true)
    expect(item.visible?(View.new(Controller.new(nil)))).to be(false)
  end

  describe "mode" do
    it "is company by default" do
      expect(described_class.config.mode).to eq("company")
      expect(described_class).to be_companies
    end

    it "is individual from APPWORK_CRM_MODE" do
      with_mode("individual") { expect(described_class).not_to be_companies }
    end

    it "refuses anything else" do
      expect { with_mode("galactic") { described_class.config } }.to raise_error(Anyway::Config::ValidationError, /mode must be one of/)
    end
  end
end
