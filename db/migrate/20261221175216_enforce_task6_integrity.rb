class EnforceTask6Integrity < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    connection.disable_referential_integrity do
      connection.transaction do
        remove_foreign_key :repair_requests, column: :requester_id
        remove_foreign_key :repair_requests, column: :assignee_id
        remove_foreign_key :repair_updates, column: :repair_request_id
        remove_foreign_key :repair_updates, column: :author_id

        # A request and the notes written by its staff must outlive their users.
        add_foreign_key :repair_requests, :users, column: :requester_id, on_delete: :restrict
        # Removing a staff member only unassigns their requests.
        add_foreign_key :repair_requests, :users, column: :assignee_id, on_delete: :nullify
        # Notes are owned by their request and disappear with it.
        add_foreign_key :repair_updates, :repair_requests, column: :repair_request_id, on_delete: :cascade
        # An authored note must outlive its author.
        add_foreign_key :repair_updates, :users, column: :author_id, on_delete: :restrict

        add_check_constraint :users, "role IN (0, 1)", name: "users_role_check"
        add_check_constraint :repair_requests, "category IN (0, 1, 2, 3, 4)",
                             name: "repair_requests_category_check"
        add_check_constraint :repair_requests, "priority IN (0, 1, 2)",
                             name: "repair_requests_priority_check"
        add_check_constraint :repair_requests, "status IN (0, 1, 2, 3)",
                             name: "repair_requests_status_check"
      end

      connection.check_all_foreign_keys_valid!
    end

    add_index :users, :role
    add_index :repair_requests, [ :status, :created_at, :id ], name: "index_repair_requests_status_created_id"
    add_index :repair_requests, [ :created_at, :id ], name: "index_repair_requests_created_id"
    add_index :repair_updates, [ :author_id, :created_at, :id ], name: "index_repair_updates_author_created_id"
    add_index :repair_updates, [ :created_at, :id ], name: "index_repair_updates_created_id"
  end

  def down
    remove_index :repair_updates, name: "index_repair_updates_created_id"
    remove_index :repair_updates, name: "index_repair_updates_author_created_id"
    remove_index :repair_requests, name: "index_repair_requests_created_id"
    remove_index :repair_requests, name: "index_repair_requests_status_created_id"
    remove_index :users, :role

    connection.disable_referential_integrity do
      connection.transaction do
        remove_check_constraint :repair_requests, name: "repair_requests_status_check"
        remove_check_constraint :repair_requests, name: "repair_requests_priority_check"
        remove_check_constraint :repair_requests, name: "repair_requests_category_check"
        remove_check_constraint :users, name: "users_role_check"

        remove_foreign_key :repair_updates, column: :author_id
        remove_foreign_key :repair_updates, column: :repair_request_id
        remove_foreign_key :repair_requests, column: :assignee_id
        remove_foreign_key :repair_requests, column: :requester_id

        add_foreign_key :repair_updates, :users, column: :author_id
        add_foreign_key :repair_updates, :repair_requests, column: :repair_request_id
        add_foreign_key :repair_requests, :users, column: :assignee_id
        add_foreign_key :repair_requests, :users, column: :requester_id
      end

      connection.check_all_foreign_keys_valid!
    end
  end
end
