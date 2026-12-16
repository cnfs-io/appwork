# What this host adds to chatter (support D9): one module per model, by name
Partitia::Support.extend_model "Appwork::Chatter::Conversation", with: "ConversationExtension"
