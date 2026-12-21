require "test_helper"

class RepairRequestsTest < ActionDispatch::IntegrationTest
  def valid_request_attributes
    {
      title: "Kitchen tap keeps dripping",
      room: "A2-105",
      category: "plumbing",
      description: "The shared kitchen tap drips continuously and wastes water.",
      priority: "urgent",
      status: "open",
      requester_id: users(:lin).id,
      assignee_id: users(:wang).id
    }
  end

  test "index renders the queue inside the repair_requests_list frame" do
    get repair_requests_path

    assert_response :success
    assert_select "turbo-frame#repair_requests_list"
    assert_select "form[data-turbo-frame='repair_requests_list'][data-turbo-action='advance']"
    assert_select "form[data-turbo-frame='repair_requests_list'] select[name='priority']"
    assert_select ".frame-loading[role='status']", text: /Updating repair requests/
    assert_select "article.request-card", count: RepairRequest.count
    assert_select "article.request-card h3", text: "Desk lamp socket sparks"
    assert_select "article.request-card h3", text: "Shower drain is blocked"
    assert_select ".chip-status", text: "Open", count: 1
    assert_select ".chip-status", text: "In progress", count: 1
    assert_select ".chip-status", text: "Resolved", count: 1
    assert_select ".chip-status", text: "Cancelled", count: 1
    assert_select ".stat-total dd", text: "4"
    assert_select "a[href='#{new_repair_request_path}']", minimum: 1
    assert_select "article.request-card h3 a[data-turbo-frame='_top']", count: RepairRequest.count
    assert_select "article.request-card .card-actions a[data-turbo-frame='_top']", count: RepairRequest.count * 2
  end

  test "index filters by status and ignores unknown status values" do
    get repair_requests_path, params: { status: "in_progress" }

    assert_response :success
    assert_select "article.request-card", count: 1
    assert_select "article.request-card.status-in_progress h3", text: "Shower drain is blocked"
    assert_select "select[name='status'] option[selected][value='in_progress']"
    assert_select ".stat-total dd", text: "4"

    get repair_requests_path, params: { status: "not_a_status" }

    assert_response :success
    assert_select "article.request-card", count: RepairRequest.count
  end

  test "index filters by priority and combines it with status and sort" do
    get repair_requests_path, params: { priority: "urgent" }

    assert_response :success
    assert_select "article.request-card", count: 1
    assert_select "article.request-card h3", text: "Desk lamp socket sparks"
    assert_select "select[name='priority'] option[selected][value='urgent']"

    get repair_requests_path, params: { status: "in_progress", priority: "normal", sort: "oldest" }
    assert_response :success
    assert_select "article.request-card", count: 1
    assert_select "article.request-card h3", text: "Shower drain is blocked"
    assert_select "select[name='status'] option[selected][value='in_progress']"
    assert_select "select[name='priority'] option[selected][value='normal']"

    get repair_requests_path, params: { status: "open", priority: "low" }
    assert_response :success
    assert_select "article.request-card", count: 0
    assert_select ".empty-state a[data-turbo-action='advance'][href='#{repair_requests_path}']", text: "show all requests"

    get repair_requests_path, params: { priority: "impossible" }
    assert_response :success
    assert_select "article.request-card", count: RepairRequest.count
  end

  test "pagination links keep the active priority filter" do
    5.times do |index|
      RepairRequest.create!(
        requester: users(:lin), title: "Urgent extra #{index}", room: "D3-20#{index}",
        category: :electrical, description: "Extra urgent request for pagination.",
        priority: :urgent, status: :open
      )
    end

    get repair_requests_path, params: { status: "open", priority: "urgent", sort: "oldest" }
    assert_response :success
    assert_select "article.request-card", count: 5
    assert_select ".pagination-current", text: "Page 1 of 2"
    assert_select "a[rel='next'][href*='priority=urgent'][href*='status=open'][href*='sort=oldest'][href*='page=2']"
    assert_select "a[rel='next'][data-turbo-action='advance']"
  end

  test "index sorts newest or oldest and falls back to newest for unknown sort values" do
    repair_requests(:sparking_socket).update_columns(created_at: 3.days.ago, updated_at: 3.days.ago)
    repair_requests(:loose_ladder).update_columns(created_at: 1.hour.ago, updated_at: 1.hour.ago)

    newest_titles = RepairRequest.order(created_at: :desc, id: :desc).limit(5).pluck(:title)
    oldest_titles = RepairRequest.order(created_at: :asc, id: :asc).limit(5).pluck(:title)

    get repair_requests_path, params: { sort: "newest" }
    assert_response :success
    assert_equal newest_titles, css_select("article.request-card h3").map { |node| node.text.strip }

    get repair_requests_path, params: { sort: "oldest" }
    assert_response :success
    assert_equal oldest_titles, css_select("article.request-card h3").map { |node| node.text.strip }
    refute_equal newest_titles, oldest_titles

    get repair_requests_path, params: { sort: "sideways" }
    assert_response :success
    assert_equal newest_titles, css_select("article.request-card h3").map { |node| node.text.strip }
  end

  test "index paginates five per page and clamps invalid page values" do
    2.times do |index|
      RepairRequest.create!(
        requester: users(:lin), title: "Extra request #{index}", room: "C2-10#{index}",
        category: :other, description: "Extra request for pagination.", priority: :normal, status: :open
      )
    end

    get repair_requests_path
    assert_response :success
    assert_select "article.request-card", count: 5
    assert_select "nav[aria-label='Repair request pages']"
    assert_select ".pagination-current", text: "Page 1 of 2"
    assert_select "a[rel='next'][href*='page=2']"
    assert_select "a[rel='prev']", count: 0

    get repair_requests_path, params: { page: 2 }
    assert_response :success
    assert_select "article.request-card", count: 1
    assert_select ".pagination-current", text: "Page 2 of 2"
    assert_select "a[rel='prev'][href*='page=1']"
    assert_select "a[rel='next']", count: 0

    get repair_requests_path, params: { page: 999 }
    assert_response :success
    assert_select ".pagination-current", text: "Page 2 of 2"
    assert_select "article.request-card", count: 1

    get repair_requests_path, params: { page: "abc" }
    assert_response :success
    assert_select ".pagination-current", text: "Page 1 of 2"

    get repair_requests_path, params: { page: [ 2 ] }
    assert_response :success
    assert_select ".pagination-current", text: "Page 1 of 2"

    get repair_requests_path, params: { page: { foo: "1" } }
    assert_response :success
    assert_select ".pagination-current", text: "Page 1 of 2"
  end

  test "empty queue offers a top-level link to create the first request" do
    RepairRequest.delete_all

    get repair_requests_path

    assert_response :success
    assert_select ".empty-state a[data-turbo-frame='_top'][href='#{new_repair_request_path}']",
                  text: "Create the first repair request"
    assert_select "nav[aria-label='Repair request pages']", count: 0
  end

  test "index eager loads requesters, assignees and notes without per-row queries" do
    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      queries << payload[:sql] if payload[:sql].present?
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
      get repair_requests_path
    end

    assert_response :success
    assert_operator queries.grep(/FROM "users"/).length, :<=, 2
    assert_equal 1, queries.grep(/FROM "repair_updates"/).length
    refute queries.any? { |sql| sql.match?(/FROM "users" WHERE "users"\."id" = \?/) }
  end

  test "show renders the request and its repair notes" do
    get repair_request_path(repair_requests(:blocked_drain))

    assert_response :success
    assert_select "h1#request-title", text: "Shower drain is blocked"
    assert_select ".detail-description", text: /Standing water in the shared shower/
    assert_select "#repair_updates .note-card", count: 1
    assert_select "#repair_updates .note-author", text: "Wang Fang"
    assert_select "#repair_updates .note-body", text: /Plumber scheduled for tomorrow/
    assert_select "a[href='#{edit_repair_request_path(repair_requests(:blocked_drain))}']"
  end

  test "show returns not found for an unknown request" do
    get repair_request_path(999_999)

    assert_response :not_found
  end

  test "new renders a form inside the repair_request_form frame with allowed options" do
    get new_repair_request_path

    assert_response :success
    assert_select "turbo-frame#repair_request_form"
    assert_select "form[action='#{repair_requests_path}'][method='post']"
    assert_select "form.record-form[data-turbo-frame='_top']"
    assert_select "form.record-form[data-controller='form-validation'][data-action='submit->form-validation#validate']"
    assert_select "input[type='submit'][data-turbo-submits-with='Saving…']"
    assert_select "turbo-frame#repair_request_form a[data-turbo-frame='_top'][href='#{repair_requests_path}']",
                  text: "Cancel"
    assert_select "input[name='repair_request[title]']"
    assert_select "textarea[name='repair_request[description]']"
    assert_select "select[name='repair_request[requester_id]'] option", text: "Lin Xiaoyu"
    assert_select "select[name='repair_request[requester_id]'] option", text: "Wang Fang", count: 0
    assert_select "select[name='repair_request[assignee_id]'] option", text: "Wang Fang"
    assert_select "select[name='repair_request[assignee_id]'] option", text: "Lin Xiaoyu", count: 0
  end

  test "edit renders the persisted values inside the repair_request_form frame" do
    request = repair_requests(:sparking_socket)

    get edit_repair_request_path(request)

    assert_response :success
    assert_select "turbo-frame#repair_request_form"
    assert_select "form[action='#{repair_request_path(request)}']"
    assert_select "form.record-form[data-turbo-frame='_top']"
    assert_select "form.record-form[data-controller='form-validation'][data-action='submit->form-validation#validate']"
    assert_select "turbo-frame#repair_request_form a[data-turbo-frame='_top'][href='#{repair_request_path(request)}']",
                  text: "Cancel"
    assert_select "input[name='_method'][value='patch']"
    assert_select "input[name='repair_request[title]'][value='Desk lamp socket sparks']"
    assert_select "input[name='repair_request[room]'][value='B3-412']"
    assert_select "select[name='repair_request[status]'] option[selected][value='open']"
  end

  test "edit returns not found for an unknown request" do
    get edit_repair_request_path(999_999)

    assert_response :not_found
  end

  test "create saves a valid request and redirects to its show page" do
    assert_difference("RepairRequest.count", 1) do
      post repair_requests_path, params: { repair_request: valid_request_attributes }
    end

    created = RepairRequest.find_by!(title: "Kitchen tap keeps dripping")
    assert_response :found
    assert_redirected_to repair_request_path(created)
    assert_equal "Kitchen tap keeps dripping", created.title
    assert_equal "plumbing", created.category
    assert_equal "urgent", created.priority
    assert_equal users(:lin), created.requester
    assert_equal users(:wang), created.assignee

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair request was created."
    assert_select "h1#request-title", text: "Kitchen tap keeps dripping"
  end

  test "create returns 422 with visible field errors and retained values" do
    attributes = valid_request_attributes.merge(title: "", room: "C4-201", description: "Keep this description.")
    attributes.delete(:assignee_id)

    assert_no_difference("RepairRequest.count") do
      post repair_requests_path, params: { repair_request: attributes }
    end

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_request_form"
    assert_select ".form-errors", text: /Title can't be blank/
    assert_select "#repair_request_title_error", text: /Title can't be blank/
    assert_select "#repair_request_title_error[data-server-error='true']"
    assert_select "input[name='repair_request[title]'][aria-invalid='true']"
    assert_select "input[name='repair_request[room]'][value='C4-201']"
    assert_select "textarea[name='repair_request[description]']", text: "Keep this description."
    assert_select "select[name='repair_request[category]'] option[selected][value='plumbing']"
    assert_select "select[name='repair_request[priority]'] option[selected][value='urgent']"
  end

  test "create rejects a student assignee with a field-level error" do
    attributes = valid_request_attributes.merge(assignee_id: users(:lin).id)

    assert_no_difference("RepairRequest.count") do
      post repair_requests_path, params: { repair_request: attributes }
    end

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_request_form"
    assert_select "#repair_request_assignee_error", text: /Assignee must be a staff member/
    assert_select "select[name='repair_request[assignee_id]'][aria-invalid='true']"
    assert_select ".form-errors", text: /Assignee must be a staff member/
  end

  test "create rejects a staff requester with a field-level error" do
    attributes = valid_request_attributes.merge(requester_id: users(:wang).id)

    assert_no_difference("RepairRequest.count") do
      post repair_requests_path, params: { repair_request: attributes }
    end

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_request_form"
    assert_select "#repair_request_requester_error", text: /Requester must be a student/
    assert_select "select[name='repair_request[requester_id]'][aria-invalid='true']"
  end

  test "create rejects an unknown requester with a field-level error" do
    attributes = valid_request_attributes.merge(requester_id: 999_999)

    assert_no_difference("RepairRequest.count") do
      post repair_requests_path, params: { repair_request: attributes }
    end

    assert_response :unprocessable_entity
    assert_select "#repair_request_requester_error", text: /Requester must exist/
    assert_select "select[name='repair_request[requester_id]'][aria-invalid='true']"
  end

  test "create rejects an assignee id that cannot resolve to a user" do
    [ 999_999, "abc" ].each do |bad_assignee_id|
      attributes = valid_request_attributes.merge(assignee_id: bad_assignee_id)

      assert_no_difference("RepairRequest.count") do
        post repair_requests_path, params: { repair_request: attributes }
      end

      assert_response :unprocessable_entity
      assert_select "turbo-frame#repair_request_form"
      assert_select "#repair_request_assignee_error", text: /Assignee must be a staff member/
      assert_select "select[name='repair_request[assignee_id]'][aria-invalid='true']"
    end
  end

  test "update rejects a staff requester and an unknown assignee without changing the record" do
    request = repair_requests(:blocked_drain)

    patch repair_request_path(request), params: {
      repair_request: {
        requester_id: users(:wang).id,
        assignee_id: 999_999
      }
    }

    assert_response :unprocessable_entity
    assert_select "#repair_request_requester_error", text: /Requester must be a student/
    assert_select "#repair_request_assignee_error", text: /Assignee must be a staff member/

    request.reload
    assert_equal users(:chen), request.requester
    assert_equal users(:wang), request.assignee
  end

  test "update saves permitted changes and redirects to the show page" do
    request = repair_requests(:blocked_drain)

    patch repair_request_path(request), params: {
      repair_request: {
        title: "Shower drain cleared",
        room: "B3-410",
        category: "plumbing",
        description: "Updated description from the resident.",
        priority: "urgent",
        status: "resolved",
        requester_id: users(:chen).id,
        assignee_id: users(:liu).id
      }
    }

    assert_response :found
    assert_redirected_to repair_request_path(request)
    request.reload
    assert_equal "Shower drain cleared", request.title
    assert_equal "urgent", request.priority
    assert_equal "resolved", request.status
    assert_equal users(:liu), request.assignee

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair request was updated."
    assert_select "h1#request-title", text: "Shower drain cleared"
  end

  test "update returns 422 with field errors and keeps the entered values" do
    request = repair_requests(:blocked_drain)

    patch repair_request_path(request), params: {
      repair_request: {
        title: "",
        room: "C4-999",
        category: "network",
        description: "Still here after the failed save.",
        priority: "urgent",
        status: "resolved",
        assignee_id: users(:lin).id
      }
    }

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_request_form"
    assert_select ".form-errors", text: /Title can't be blank/
    assert_select "#repair_request_title_error", text: /Title can't be blank/
    assert_select "#repair_request_assignee_error", text: /Assignee must be a staff member/
    assert_select "select[name='repair_request[assignee_id]'][aria-invalid='true']"
    assert_select "input[name='repair_request[room]'][value='C4-999']"
    assert_select "textarea[name='repair_request[description]']", text: "Still here after the failed save."
    assert_select "select[name='repair_request[priority]'] option[selected][value='urgent']"
    assert_select "select[name='repair_request[status]'] option[selected][value='resolved']"
    assert_select "select[name='repair_request[category]'] option[selected][value='network']"

    request.reload
    assert_equal "Shower drain is blocked", request.title
    assert_equal "in_progress", request.status
    assert_equal "normal", request.priority
  end

  test "missing records return 404 for show, edit, update and delete" do
    get repair_request_path(999_999)
    assert_response :not_found

    get edit_repair_request_path(999_999)
    assert_response :not_found

    patch repair_request_path(999_999), params: { repair_request: { title: "Nobody" } }
    assert_response :not_found

    delete repair_request_path(999_999)
    assert_response :not_found
  end

  test "destroy deletes the request and its notes and redirects to the queue" do
    request = repair_requests(:blocked_drain)

    assert_difference([ "RepairRequest.count", "RepairUpdate.count" ], -1) do
      delete repair_request_path(request)
    end

    assert_response :found
    assert_redirected_to repair_requests_path
    refute RepairUpdate.exists?(repair_request_id: request.id)

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair request was deleted."
  end

  test "destroy with stream=list refreshes the queue frame, counters and flash" do
    request = repair_requests(:blocked_drain)

    assert_difference("RepairRequest.count", -1) do
      delete repair_request_path(request),
             params: { stream: "list", status: "in_progress", sort: "newest", page: 1 },
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action='update'][target='repair_requests_list']", count: 1
    assert_select "turbo-stream[action='replace'][target='repair_requests_stats']", count: 1
    assert_select "turbo-stream[action='replace'][target='flash']", count: 1
    assert_select "turbo-stream[target='flash'] .flash-notice", text: "Repair request was deleted."
    assert_select "turbo-stream[target='repair_requests_list'] .empty-state", text: /No repair requests match this view\./
    assert_select "turbo-stream[target='repair_requests_stats'] .stat-total dd", text: "3"
  end

  test "destroy without stream=list falls back to a redirect even for a Turbo Stream request" do
    request = repair_requests(:duplicate_wifi)

    assert_difference("RepairRequest.count", -1) do
      delete repair_request_path(request), headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :found
    assert_redirected_to repair_requests_path
  end
end
