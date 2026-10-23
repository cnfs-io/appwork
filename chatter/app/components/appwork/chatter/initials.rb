module Appwork
  module Chatter
    # A participant's initials in a circle (no images: participants are any host model)
    class Initials < Partitia::Ui::Component
      def initialize(label, size: :md)
        @label = label.to_s
        @size = size
      end

      def view_template
        span(class: [ "inline-flex shrink-0 items-center justify-center rounded-full bg-muted font-semibold text-muted-foreground",
                      @size == :sm ? "size-8 text-xs" : "size-10 text-sm" ], aria_hidden: "true") { initials }
      end

      private

      def initials
        words = @label.split(/[\s@._-]+/).reject(&:empty?)
        (words.size > 1 ? words.first(2).map { |word| word[0] } : [ @label[0, 2] ]).join.upcase
      end
    end
  end
end
