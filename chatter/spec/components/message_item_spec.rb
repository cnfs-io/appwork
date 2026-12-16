require "rails_helper"

# Render specs (partitia AGENTS.md, "Screens"): the component in a controller's view context
RSpec.describe Appwork::Chatter::MessageItem do
  def render_component(component)
    controller = ApplicationController.new
    controller.request = ActionDispatch::TestRequest.create("HTTP_HOST" => "example.com")
    Nokogiri::HTML.fragment(controller.view_context.render(component))
  end

  it "shows the sender, the time and the content, escaped, under the message's dom id" do
    alice = create(:person, name: "Ada Lovelace")
    message = create(:appwork_chatter_message, sender: alice, content: "<b>hi</b>\nthere",
                     conversation: Appwork::Chatter::Conversation.find_or_create_direct(alice, create(:person)))

    html = render_component(described_class.new(message: message))

    item = html.at("#message_#{message.id}")
    expect(item.text).to include("Ada Lovelace", "AL")
    expect(item.at("time")["datetime"]).to eq(message.created_at.iso8601)
    expect(item.at("[data-chatter=content]").inner_html).to eq("&lt;b&gt;hi&lt;/b&gt;\nthere")
  end

  it "styles with the semantic tokens only" do
    message = create(:appwork_chatter_message)

    classes = render_component(described_class.new(message: message)).css("[class]").flat_map { |node| node["class"].split }

    expect(classes.grep(/\A(bg|text|border)-(slate|gray|zinc|neutral|stone|red|indigo|blue|green|white|black)/)).to be_empty
  end
end
