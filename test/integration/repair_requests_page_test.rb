require "test_helper"

class RepairRequestsPageTest < ActionDispatch::IntegrationTest
  test "root renders every seeded repair request as a read-only card" do
    get root_path

    assert_response :success
    assert_select "main#main-content"
    assert_select "h1", text: /Repairs, tracked from report to resolution\./
    assert_select "article.request-card", count: RepairRequest.count
    assert_select "article.request-card h3", text: "Desk lamp socket sparks"
    assert_select "article.request-card h3", text: "Shower drain is blocked"
    assert_select "article.request-card h3", text: "Bunk bed ladder is loose"
    assert_select "article.request-card h3", text: "Wi-Fi drops every evening (duplicate)"
    assert_select "form", count: 0
  end

  test "shows status chips, priorities and the seeded summary counts" do
    get root_path

    assert_select "article.status-open", count: 1
    assert_select "article.status-in_progress", count: 1
    assert_select "article.status-resolved", count: 1
    assert_select "article.status-cancelled", count: 1

    assert_select ".chip-status", text: "Open", count: 1
    assert_select ".chip-status", text: "In progress", count: 1
    assert_select ".chip-status", text: "Resolved", count: 1
    assert_select ".chip-status", text: "Cancelled", count: 1
    assert_select ".chip-priority.priority-urgent", text: "Urgent priority", count: 1

    assert_select ".stat-total dd", text: "4"
    assert_select ".stat dt", text: "Open"
    assert_select ".stat dd", text: "1", count: 4
  end

  test "repair_requests path exposes the same queue" do
    get repair_requests_path

    assert_response :success
    assert_select "article.request-card", count: RepairRequest.count
  end

  test "page loads the bundled Turbo and Stimulus application module" do
    get root_path

    assert_select "script[type='module'][src*='/assets/application']"
    assert_select "link[rel='stylesheet'][href*='/assets/application']"
  end
end
