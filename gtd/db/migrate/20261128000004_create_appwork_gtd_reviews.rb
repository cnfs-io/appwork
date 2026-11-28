class CreateAppworkGtdReviews < ActiveRecord::Migration[8.1]
  def change
    # One row per weekly review completed
    create_table :appwork_gtd_reviews do |t|
      t.text :notes
      t.datetime :completed_at, null: false
      t.references :owner, polymorphic: true, null: false

      t.timestamps
    end
  end
end
