class AddPriorityFilterIndex < ActiveRecord::Migration[8.1]
  def change
    add_index :repair_requests, [ :priority, :created_at, :id ],
              name: "index_repair_requests_priority_created_id"
  end
end
