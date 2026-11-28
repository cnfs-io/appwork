module Appwork
  module Gtd
    # The weekly review: walk the lists, then mark it done
    class ReviewsController < ApplicationController
      def show
        render Views::Reviews::Show.new(review: WeeklyReview.new(current_owner), counts: { inbox: inbox_count })
      end

      def create
        owned(Review).create!(notes: params.dig(:review, :notes))
        redirect_to review_path, notice: t("appwork_gtd.flash.reviewed"), status: :see_other
      end
    end
  end
end
