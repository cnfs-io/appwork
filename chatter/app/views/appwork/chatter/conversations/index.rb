module Appwork
  module Chatter
    module Views
      module Conversations
        # The participant's conversations, most recent first, and starting a new one: a direct
        # message with someone, or a named group
        class Index < Partitia::Ui::View
          # entries: Appwork::Chatter::Inbox::Entry; candidates: participants one may message
          def initialize(entries:, candidates: [])
            @entries = entries
            @candidates = candidates
          end

          def view_template
            page_header(t("appwork_chatter.conversations.index.title"), description: t("appwork_chatter.conversations.index.description"))

            div(class: "grid gap-6 lg:grid-cols-3") do
              div(class: "lg:col-span-2") { @entries.empty? ? empty_state : conversation_list }
              div(class: "space-y-6") do
                new_direct
                new_group
              end
            end
          end

          private

          def page_title = t("appwork_chatter.conversations.index.title")

          def conversation_list
            Card(class: "overflow-hidden") do
              ul(class: "divide-y divide-border", id: "conversations") do
                @entries.each { |entry| conversation_row(entry) }
              end
            end
          end

          def conversation_row(entry)
            li(id: dom_id(entry.conversation)) do
              a(href: appwork_chatter.conversation_path(entry.conversation),
                class: "flex items-center gap-4 px-5 py-4 transition-colors hover:bg-muted/50") do
                render Initials.new(entry.title)
                div(class: "min-w-0 flex-1") do
                  div(class: "flex items-center gap-2") do
                    span(class: "truncate font-medium") { entry.title }
                    Badge(variant: :outline, size: :sm) { t("appwork_chatter.conversations.group_badge", count: entry.members) } if entry.group
                  end
                  p(class: "truncate text-sm text-muted-foreground") { preview(entry.last_message) }
                end
                if entry.last_message
                  time(datetime: entry.last_message.created_at.iso8601, class: "shrink-0 text-xs text-muted-foreground") do
                    t("appwork_chatter.conversations.ago", time: time_ago(entry.last_message.created_at))
                  end
                end
              end
            end
          end

          def preview(message)
            return t("appwork_chatter.conversations.no_messages") unless message

            "#{message.sender.chatter_display_name}: #{message.content}"
          end

          def time_ago(time) = view_context.time_ago_in_words(time)

          def empty_state
            Card(class: "p-10 text-center") do
              Heading(level: 3, class: "mb-1") { t("appwork_chatter.conversations.index.empty_title") }
              Text(size: "2", weight: "muted") { t("appwork_chatter.conversations.index.empty") }
            end
          end

          def new_direct
            Card do
              CardHeader do
                CardTitle(class: "text-base") { t("appwork_chatter.conversations.direct_form.title") }
                CardDescription { t("appwork_chatter.conversations.direct_form.description") }
              end
              CardContent do
                if @candidates.empty?
                  Text(size: "2", weight: "muted") { t("appwork_chatter.conversations.no_candidates") }
                else
                  form_for_action(action: appwork_chatter.conversations_path, id: "new_direct", class: "flex items-center gap-2") do
                    input(type: "hidden", name: "kind", value: "direct", autocomplete: "off")
                    label(for: "participant_gid", class: "sr-only") { t("appwork_chatter.conversations.direct_form.label") }
                    NativeSelect(id: "participant_gid", name: "participant_gid", required: true, class: "w-full") do
                      option(value: "") { t("appwork_chatter.conversations.direct_form.prompt") }
                      @candidates.each { |participant| option(value: participant.to_gid.to_s) { participant.chatter_display_name } }
                    end
                    Button(type: :submit, variant: :secondary) { t("appwork_chatter.conversations.direct_form.submit") }
                  end
                end
              end
            end
          end

          def new_group
            return if @candidates.empty?

            Card do
              CardHeader do
                CardTitle(class: "text-base") { t("appwork_chatter.conversations.group_form.title") }
                CardDescription { t("appwork_chatter.conversations.group_form.description") }
              end
              CardContent do
                form_for_action(action: appwork_chatter.conversations_path, id: "new_group", class: "space-y-4") do
                  input(type: "hidden", name: "kind", value: "group", autocomplete: "off")
                  div(class: "space-y-2") do
                    label(for: "group_name", class: "text-sm font-medium leading-none") { t("appwork_chatter.conversations.group_form.name") }
                    Input(type: :text, id: "group_name", name: "name", required: true, autocomplete: "off")
                  end
                  fieldset(class: "space-y-2") do
                    legend(class: "mb-2 text-sm font-medium leading-none") { t("appwork_chatter.conversations.group_form.members") }
                    @candidates.each { |participant| member_checkbox(participant) }
                  end
                  Button(type: :submit, variant: :secondary, class: "w-full") { t("appwork_chatter.conversations.group_form.submit") }
                end
              end
            end
          end

          def member_checkbox(participant)
            gid = participant.to_gid.to_s
            id = "member_#{gid.parameterize}"
            div(class: "flex items-center gap-2") do
              input(type: "checkbox", id: id, name: "member_gids[]", value: gid, class: "size-4 rounded-sm border-border accent-primary")
              label(for: id, class: "text-sm") { participant.chatter_display_name }
            end
          end
        end
      end
    end
  end
end
