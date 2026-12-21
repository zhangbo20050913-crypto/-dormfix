class CreateRepairRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :repair_requests do |t|
      t.references :requester, null: false, foreign_key: { to_table: :users }
      t.references :assignee, null: true, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.string :room, null: false
      t.integer :category, null: false, default: 4
      t.text :description, null: false
      t.integer :priority, null: false, default: 1
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :repair_requests, [ :status, :priority ]
    add_index :repair_requests, :created_at
  end
end
