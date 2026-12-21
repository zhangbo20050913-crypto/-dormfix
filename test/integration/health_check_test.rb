require "test_helper"

class HealthCheckTest < ActionDispatch::IntegrationTest
  test "GET /up returns a successful health check" do
    get "/up"

    assert_response :success
  end
end
