# A person's reviews by when they were done (the weekly review's "last review"), without a
# scan of everyone's. Additive: released migrations are never edited.
class AddOwnerCompletedAtIndexToAppworkGtdReviews < ActiveRecord::Migration[8.1]
  def change
    add_index :appwork_gtd_reviews, %i[owner_type owner_id completed_at], name: "index_appwork_gtd_reviews_on_owner_and_completed_at"
  end
end
