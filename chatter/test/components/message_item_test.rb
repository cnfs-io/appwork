require "test_helper"

# Render tests (partitia AGENTS.md, "Screens"): the component in a controller's view context
class Appwork::Chatter::MessageItemTest < ActiveSupport::TestCase
  def render_component(component)
    controller = ApplicationController.new
    controller.request = ActionDispatch::TestRequest.create("HTTP_HOST" => "example.com")
    Nokogiri::HTML.fragment(controller.view_context.render(component))
  end

  test "shows the sender, the time and the content, escaped, under the message's dom id" do
    alice = create(:person, name: "Ada Lovelace")
    message = create(:appwork_chatter_message, sender: alice, content: "<b>hi</b>\nthere",
                     conversation: Appwork::Chatter::Conversation.find_or_create_direct(alice, create(:person)))

    html = render_component(Appwork::Chatter::MessageItem.new(message: message))

    item = html.at("#message_#{message.id}")

    assert_includes item.text, "Ada Lovelace"
    assert_includes item.text, "AL"
    assert_equal message.created_at.iso8601, item.at("time")["datetime"]
    assert_equal "&lt;b&gt;hi&lt;/b&gt;\nthere", item.at("[data-chatter=content]").inner_html
  end

  test "styles with the semantic tokens only" do
    message = create(:appwork_chatter_message)

    classes = render_component(Appwork::Chatter::MessageItem.new(message: message)).css("[class]").flat_map { |node| node["class"].split }

    assert_empty classes.grep(/\A(bg|text|border)-(slate|gray|zinc|neutral|stone|red|indigo|blue|green|white|black)/)
  end
end
