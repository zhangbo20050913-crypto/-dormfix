require "test_helper"

class RepairRequestTest < ActiveSupport::TestCase
  test "fixtures are valid and cover the statuses" do
    assert repair_requests(:sparking_socket).valid?
    assert repair_requests(:sparking_socket).open?
    assert repair_requests(:sparking_socket).urgent?
    assert_nil repair_requests(:sparking_socket).assignee
    assert repair_requests(:blocked_drain).in_progress?
    assert repair_requests(:loose_ladder).resolved?
    assert repair_requests(:duplicate_wifi).cancelled?
  end

  test "new requests default to open, normal priority and other category" do
    request = RepairRequest.new

    assert request.open?
    assert request.normal?
    assert request.other?
  end

  test "database defaults match the model defaults even for raw inserts" do
    now = Time.current
    RepairRequest.insert_all!([ {
      requester_id: users(:lin).id,
      title: "Inserted without category, priority or status",
      room: "B9-101",
      description: "Written without the optional enum columns.",
      created_at: now,
      updated_at: now
    } ])

    request = RepairRequest.find_by!(title: "Inserted without category, priority or status")

    assert request.other?
    assert request.normal?
    assert request.open?
  end

  test "requires a requester, title, room and description" do
    request = RepairRequest.new(requester: nil, title: "", room: "", description: "")

    assert_not request.valid?
    %i[requester title room description].each do |attribute|
      assert request.errors[attribute].any?, "expected an error on #{attribute}"
    end
  end

  test "rejects a student as assignee" do
    request = repair_requests(:sparking_socket)
    request.assignee = users(:lin)

    assert_not request.valid?
    assert_includes request.errors[:assignee], "must be a staff member"
  end

  test "accepts a staff member as assignee" do
    request = repair_requests(:sparking_socket)
    request.assignee = users(:wang)

    assert request.valid?
  end

  test "rejects a staff member as requester" do
    request = RepairRequest.new(
      requester: users(:wang), title: "Reported by staff", room: "A1-101",
      description: "Only students should submit repair requests.", category: :other
    )

    assert_not request.valid?
    assert_includes request.errors[:requester], "must be a student"
  end

  test "rejects an assignee id that does not resolve to a staff user" do
    attributes = {
      requester: users(:lin), title: "Unknown assignee", room: "B2-202",
      description: "The assignee id is present but no such user exists.", category: :other
    }

    [ 999_999, "abc" ].each do |bad_assignee_id|
      request = RepairRequest.new(attributes.merge(assignee_id: bad_assignee_id))

      assert_not request.valid?, "expected assignee_id=#{bad_assignee_id.inspect} to be invalid"
      assert_includes request.errors[:assignee], "must be a staff member"
    end
  end

  test "destroying a request also destroys its repair updates" do
    request = repair_requests(:blocked_drain)

    assert_difference("RepairUpdate.count", -1) do
      request.destroy!
    end
  end
end
