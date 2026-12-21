require "test_helper"

class RepairUpdateTest < ActiveSupport::TestCase
  test "fixtures are valid" do
    assert repair_updates(:drain_scheduled).valid?
    assert repair_updates(:ladder_fixed).valid?
  end

  test "requires a body" do
    update = RepairUpdate.new(
      repair_request: repair_requests(:sparking_socket),
      author: users(:wang),
      body: "   "
    )

    assert_not update.valid?
    assert update.errors[:body].any?
  end

  test "requires a repair request and an author" do
    update = RepairUpdate.new(body: "A note", repair_request: nil, author: nil)

    assert_not update.valid?
    assert update.errors[:repair_request].any?
    assert update.errors[:author].any?
  end

  test "rejects a student as author" do
    update = RepairUpdate.new(
      repair_request: repair_requests(:sparking_socket),
      author: users(:lin),
      body: "Trying to write a staff note"
    )

    assert_not update.valid?
    assert_includes update.errors[:author], "must be a staff member"
  end

  test "links an update to its request and author" do
    update = repair_updates(:drain_scheduled)

    assert_includes update.repair_request.repair_updates, update
    assert_equal users(:wang), update.author
  end

  test "rejects a note whose author id or request id does not resolve to a record" do
    [ 999_999, "abc" ].each do |bad_id|
      update = RepairUpdate.new(
        repair_request_id: bad_id,
        author_id: bad_id,
        body: "This note points at records that do not exist."
      )

      assert_not update.valid?, "expected ids=#{bad_id.inspect} to be invalid"
      assert update.errors[:author].any?
      assert update.errors[:repair_request].any?
    end
  end
end
