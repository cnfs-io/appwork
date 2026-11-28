class CreateAppworkCrmStages < ActiveRecord::Migration[8.1]
  def change
    # The pipeline's stages, in position order; kind open, won or lost (won and lost close a deal)
    create_table :appwork_crm_stages do |t|
      t.string :name, null: false
      t.integer :position, null: false
      t.integer :kind, null: false, default: 0

      t.timestamps
    end

    add_index :appwork_crm_stages, :position
  end
end
