require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "fixtures cover students and staff" do
    assert users(:lin).student?
    assert users(:wang).staff?
    assert users(:wang).valid?
  end

  test "normalizes email before validation" do
    user = User.new(name: "Test Student", email: "  Test.Student@DormFix.Example  ", role: :student)

    assert user.valid?
    assert_equal "test.student@dormfix.example", user.email
  end

  test "rejects a duplicate email regardless of case" do
    user = User.new(name: "Copy", email: "LIN.XIAOYU@dormfix.example", role: :student)

    assert_not user.valid?
    assert user.errors[:email].any?
  end

  test "database enforces case-insensitive email uniqueness" do
    now = Time.current

    assert_raises(ActiveRecord::RecordNotUnique) do
      User.insert_all!([ {
        name: "Raw Copy",
        email: "LIN.XIAOYU@dormfix.example",
        role: 0,
        created_at: now,
        updated_at: now
      } ])
    end
  end

  test "requires a name and a valid email address" do
    user = User.new(name: "", email: "not-an-email", role: :student)

    assert_not user.valid?
    assert user.errors[:name].any?
    assert user.errors[:email].any?
  end

  test "links submitted requests and assigned requests" do
    assert_includes users(:lin).repair_requests, repair_requests(:sparking_socket)
    assert_includes users(:wang).assigned_requests, repair_requests(:blocked_drain)
  end
end
