class CreateRepairUpdates < ActiveRecord::Migration[8.1]
  def change
    create_table :repair_updates do |t|
      t.references :repair_request, null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.text :body, null: false

      t.timestamps
    end

    add_index :repair_updates, [ :repair_request_id, :created_at ]
  end
end
