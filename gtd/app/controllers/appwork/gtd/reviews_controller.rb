module Appwork
  module Gtd
    # The weekly review: walk the lists, then mark it done
    class ReviewsController < ApplicationController
      def show
        render Views::Reviews::Show.new(review: WeeklyReview.new(current_owner), counts: { inbox: inbox_count })
      end

      def create
        notes = params.expect(review: [ :notes ])[:notes] if params.key?(:review)
        owned(Review).create!(notes: notes)
        redirect_to review_path, notice: t("appwork_gtd.flash.reviewed"), status: :see_other
      end
    end
  end
end
