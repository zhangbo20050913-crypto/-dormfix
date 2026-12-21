require "test_helper"

class DatabaseIntegrityTest < ActiveSupport::TestCase
  def connection
    ActiveRecord::Base.connection
  end

  test "foreign keys declare explicit on delete policies" do
    request_foreign_keys = connection.foreign_keys("repair_requests").index_by(&:column)
    update_foreign_keys = connection.foreign_keys("repair_updates").index_by(&:column)

    assert_equal :restrict, request_foreign_keys["requester_id"].on_delete
    assert_equal :nullify, request_foreign_keys["assignee_id"].on_delete
    assert_equal :cascade, update_foreign_keys["repair_request_id"].on_delete
    assert_equal :restrict, update_foreign_keys["author_id"].on_delete
  end

  test "indexes cover the route filters, sorts and lookups" do
    assert connection.index_exists?(:users, :role)
    assert connection.index_exists?(:users, :email, unique: true)
    assert connection.index_exists?(:repair_requests, [ :status, :created_at, :id ],
                                    name: "index_repair_requests_status_created_id")
    assert connection.index_exists?(:repair_requests, [ :priority, :created_at, :id ],
                                    name: "index_repair_requests_priority_created_id")
    assert connection.index_exists?(:repair_requests, [ :created_at, :id ],
                                    name: "index_repair_requests_created_id")
    assert connection.index_exists?(:repair_requests, :requester_id)
    assert connection.index_exists?(:repair_requests, :assignee_id)
    assert connection.index_exists?(:repair_updates, [ :author_id, :created_at, :id ],
                                    name: "index_repair_updates_author_created_id")
    assert connection.index_exists?(:repair_updates, [ :created_at, :id ],
                                    name: "index_repair_updates_created_id")
    assert connection.index_exists?(:repair_updates, [ :repair_request_id, :created_at ])
  end

  test "check constraints mirror the model enums" do
    request_checks = connection.check_constraints("repair_requests").map(&:name)
    user_checks = connection.check_constraints("users").map(&:name)

    assert_includes request_checks, "repair_requests_category_check"
    assert_includes request_checks, "repair_requests_priority_check"
    assert_includes request_checks, "repair_requests_status_check"
    assert_includes user_checks, "users_role_check"
  end

  test "raw writes outside the enum ranges violate check constraints" do
    now = Time.current

    [ 2, 9, -1 ].each do |bad_role|
      assert_raises(ActiveRecord::StatementInvalid) do
        User.insert_all!([ {
          name: "Invalid role", email: "role-#{bad_role}@dormfix.example",
          role: bad_role, created_at: now, updated_at: now
        } ])
      end
    end

    {
      category: 5,
      priority: 3,
      status: 4
    }.each do |column, bad_value|
      attributes = {
        requester_id: users(:lin).id, title: "Invalid #{column}", room: "B1-101",
        category: 0, priority: 1, status: 0, description: "Out-of-range value.",
        created_at: now, updated_at: now
      }.merge(column => bad_value)

      assert_raises(ActiveRecord::StatementInvalid, "#{column}=#{bad_value} should be rejected") do
        RepairRequest.insert_all!([ attributes ])
      end
    end
  end

  test "deleting a request directly in SQL cascades to its repair updates" do
    request = repair_requests(:blocked_drain)
    assert request.repair_updates.exists?, "fixture needs at least one note"

    RepairRequest.where(id: request.id).delete_all

    assert_equal 0, RepairUpdate.where(repair_request_id: request.id).count
  end

  test "deleting a staff assignee directly in SQL nullifies assigned requests" do
    staff = User.create!(name: "Temp Staff", email: "temp.staff@dormfix.example", role: :staff)
    request = repair_requests(:sparking_socket)
    request.update!(assignee: staff)

    User.where(id: staff.id).delete_all

    assert_nil request.reload.assignee_id
  end

  test "deleting a requester directly in SQL is restricted" do
    requester = users(:lin)
    request_ids = requester.repair_requests.pluck(:id)
    assert request_ids.any?

    assert_raises(ActiveRecord::InvalidForeignKey) do
      User.where(id: requester.id).delete_all
    end

    assert_equal request_ids.sort, requester.repair_requests.reload.pluck(:id).sort
  end

  test "deleting a note author directly in SQL is restricted" do
    staff = User.create!(name: "Temp Author", email: "temp.author@dormfix.example", role: :staff)
    note = RepairUpdate.create!(
      repair_request: repair_requests(:sparking_socket),
      author: staff,
      body: "Temporary note for the delete-policy test."
    )

    assert_raises(ActiveRecord::InvalidForeignKey) do
      User.where(id: staff.id).delete_all
    end

    assert RepairUpdate.exists?(note.id)
  end
end
