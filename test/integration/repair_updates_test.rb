require "test_helper"

class RepairUpdatesTest < ActionDispatch::IntegrationTest
  def valid_update_attributes
    {
      repair_request_id: repair_requests(:blocked_drain).id,
      author_id: users(:wang).id,
      body: "Technician replaced the drain cover and checked the water flow."
    }
  end

  test "index renders repair notes and the filter form inside the repair_updates_list frame" do
    get repair_updates_path

    assert_response :success
    assert_select "header a[href='#{repair_updates_path}']", text: "Repair notes"
    assert_select "turbo-frame#repair_updates_list"
    assert_select "form[data-turbo-frame='repair_updates_list'][data-turbo-action='advance']"
    assert_select ".frame-loading[role='status']", text: /Updating repair notes/
    assert_select "article.note-card", count: RepairUpdate.count
    assert_select "li[id^='repair_update_']", count: RepairUpdate.count
    assert_select "article.note-card .note-author", text: "Wang Fang"
    assert_select "article.note-card .note-author", text: "Liu Qiang"
    assert_select "article.note-card .note-body", text: /Plumber scheduled for tomorrow at 09:00\./
    assert_select "article.note-card .note-body", text: /Replaced two missing bolts/
    assert_select "article.note-card a[data-turbo-frame='_top'][href='#{repair_request_path(repair_requests(:blocked_drain), anchor: 'repair_updates')}']", minimum: 1
    assert_select "a[href='#{new_repair_update_path}']", minimum: 1
  end

  test "index filters by staff author and ignores unknown author values" do
    get repair_updates_path, params: { author_id: users(:liu).id }

    assert_response :success
    assert_select "article.note-card", count: 1
    assert_select "article.note-card .note-body", text: /Replaced two missing bolts/
    assert_select "select[name='author_id'] option[selected][value='#{users(:liu).id}']"

    get repair_updates_path, params: { author_id: users(:lin).id }
    assert_response :success
    assert_select "article.note-card", count: RepairUpdate.count

    [ 999_999, "abc", [ users(:wang).id ] ].each do |bad_author_id|
      get repair_updates_path, params: { author_id: bad_author_id }
      assert_response :success
      assert_select "article.note-card", count: RepairUpdate.count
    end
  end

  test "index sorts newest or oldest and falls back to newest for unknown sort values" do
    repair_updates(:drain_scheduled).update_columns(created_at: 2.days.ago, updated_at: 2.days.ago)
    repair_updates(:ladder_fixed).update_columns(created_at: 1.hour.ago, updated_at: 1.hour.ago)

    newest_bodies = RepairUpdate.order(created_at: :desc, id: :desc).limit(5).pluck(:body)
    oldest_bodies = RepairUpdate.order(created_at: :asc, id: :asc).limit(5).pluck(:body)

    get repair_updates_path, params: { sort: "newest" }
    assert_response :success
    assert_equal newest_bodies, css_select("article.note-card .note-body").map { |node| node.text.strip }

    get repair_updates_path, params: { sort: "oldest" }
    assert_response :success
    assert_equal oldest_bodies, css_select("article.note-card .note-body").map { |node| node.text.strip }
    refute_equal newest_bodies, oldest_bodies

    get repair_updates_path, params: { sort: "sideways" }
    assert_response :success
    assert_equal newest_bodies, css_select("article.note-card .note-body").map { |node| node.text.strip }
  end

  test "index paginates and keeps author and sort parameters in pagination links" do
    author = users(:wang)
    5.times do |index|
      RepairUpdate.create!(
        repair_request: repair_requests(:blocked_drain), author: author,
        body: "Follow-up staff note #{index} about the drain."
      )
    end

    get repair_updates_path, params: { author_id: author.id, sort: "oldest" }

    assert_response :success
    assert_select "article.note-card", count: 5
    assert_select "nav[aria-label='Repair note pages']"
    assert_select ".pagination-current", text: "Page 1 of 2"
    assert_select "a[rel='next'][href*='author_id=#{author.id}'][href*='sort=oldest'][href*='page=2']"
    assert_select "a[rel='next'][data-turbo-action='advance']"
    assert_select "a[rel='prev']", count: 0

    get repair_updates_path, params: { author_id: author.id, sort: "oldest", page: 2 }
    assert_response :success
    assert_select "article.note-card", count: 1
    assert_select ".pagination-current", text: "Page 2 of 2"
    assert_select "a[rel='prev'][href*='author_id=#{author.id}'][href*='sort=oldest'][href*='page=1']"

    get repair_updates_path, params: { page: [ 2 ] }
    assert_response :success
    assert_select ".pagination-current", text: "Page 1 of 2"

    get repair_updates_path, params: { page: { foo: "1" } }
    assert_response :success
    assert_select ".pagination-current", text: "Page 1 of 2"
  end

  test "index eager loads authors and requests without per-row queries" do
    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      queries << payload[:sql] if payload[:sql].present?
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
      get repair_updates_path
    end

    assert_response :success
    assert_operator queries.grep(/FROM "users"/).length, :<=, 2
    assert_operator queries.grep(/FROM "repair_requests"/).length, :<=, 2
    refute queries.any? { |sql| sql.match?(/FROM "users" WHERE "users"\."id" = \?/) }
    refute queries.any? { |sql| sql.match?(/FROM "repair_requests" WHERE "repair_requests"\."id" = \?/) }
  end

  test "show renders a note with its author and parent request" do
    note = repair_updates(:drain_scheduled)

    get repair_update_path(note)

    assert_response :success
    assert_select "h1#note-title", text: /Update on .*Shower drain is blocked/
    assert_select ".detail-description", text: /Plumber scheduled for tomorrow at 09:00\./
    assert_select ".detail-meta dd", text: "Wang Fang"
    assert_select ".detail-meta a[href='#{repair_request_path(note.repair_request_id, anchor: 'repair_updates')}']"
    assert_select "a[href='#{edit_repair_update_path(note)}']", text: "Edit note"
    assert_select "form[action='#{repair_update_path(note)}'] input[name='_method'][value='delete']"
  end

  test "show returns not found for an unknown note" do
    get repair_update_path(999_999)

    assert_response :not_found
  end

  test "new renders the note form inside the repair_update_form frame with staff-only authors" do
    get new_repair_update_path

    assert_response :success
    assert_select "turbo-frame#repair_update_form"
    assert_select "form.record-form[data-turbo-frame='_top'][action='#{repair_updates_path}'][method='post']"
    assert_select "form.record-form[data-controller='form-validation'][data-action='submit->form-validation#validate']"
    assert_select "input[type='submit'][data-turbo-submits-with='Saving…']"
    assert_select "textarea[name='repair_update[body]']"
    assert_select "select[name='repair_update[author_id]'] option", text: "Wang Fang"
    assert_select "select[name='repair_update[author_id]'] option", text: "Liu Qiang"
    assert_select "select[name='repair_update[author_id]'] option", text: "Lin Xiaoyu", count: 0
    assert_select "select[name='repair_update[repair_request_id]'] option", text: /Shower drain is blocked/
    assert_select "turbo-frame#repair_update_form a[data-turbo-frame='_top'][href='#{repair_updates_path}']", text: "Cancel"
  end

  test "new preselects a valid repair request from the query string and ignores invalid ids" do
    request = repair_requests(:blocked_drain)

    get new_repair_update_path(repair_request_id: request.id)

    assert_response :success
    assert_select "select[name='repair_update[repair_request_id]'] option[selected][value='#{request.id}']"
    assert_select "turbo-frame#repair_update_form a[data-turbo-frame='_top'][href='#{repair_request_path(request.id, anchor: 'repair_updates')}']", text: "Cancel"

    get new_repair_update_path(repair_request_id: 999_999)
    assert_response :success
    assert_select "select[name='repair_update[repair_request_id]'] option[value='999999']", count: 0
    assert_select "select[name='repair_update[repair_request_id]'] option[selected]", count: 0
  end

  test "edit renders the persisted note inside the repair_update_form frame" do
    note = repair_updates(:drain_scheduled)

    get edit_repair_update_path(note)

    assert_response :success
    assert_select "turbo-frame#repair_update_form"
    assert_select "form.record-form[data-turbo-frame='_top'][action='#{repair_update_path(note)}']"
    assert_select "input[name='_method'][value='patch']"
    assert_select "textarea[name='repair_update[body]']", text: /Plumber scheduled for tomorrow at 09:00\./
    assert_select "select[name='repair_update[author_id]'] option[selected][value='#{note.author_id}']"
    assert_select "select[name='repair_update[repair_request_id]'] option[selected][value='#{note.repair_request_id}']"
    assert_select "turbo-frame#repair_update_form a[data-turbo-frame='_top'][href='#{repair_request_path(note.repair_request_id, anchor: 'repair_updates')}']", text: "Cancel"
  end

  test "edit returns not found for an unknown note" do
    get edit_repair_update_path(999_999)

    assert_response :not_found
  end

  test "create saves a valid note and redirects to the request progress history" do
    request = repair_requests(:blocked_drain)

    assert_difference("RepairUpdate.count", 1) do
      post repair_updates_path, params: {
        repair_update: valid_update_attributes.merge(id: 999_999, created_at: "2000-01-01")
      }
    end

    created = RepairUpdate.find_by!(body: valid_update_attributes[:body])
    refute_equal 999_999, created.id
    assert_operator created.created_at, :>, Time.zone.parse("2001-01-01")
    assert_response :found
    assert_redirected_to repair_request_path(request.id, anchor: "repair_updates")
    assert_equal users(:wang), created.author
    assert_equal request, created.repair_request

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair note was added."
    assert_select "#repair_updates .note-body", text: /Technician replaced the drain cover/
  end

  test "create returns 422 with visible body errors and retains the selected request and author" do
    request = repair_requests(:blocked_drain)
    author = users(:wang)

    assert_no_difference("RepairUpdate.count") do
      post repair_updates_path, params: {
        repair_update: { repair_request_id: request.id, author_id: author.id, body: "" }
      }
    end

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_update_form"
    assert_select ".form-errors", text: /Body can't be blank/
    assert_select "#repair_update_body_error", text: /Body can't be blank/
    assert_select "textarea[name='repair_update[body]'][aria-invalid='true']"
    assert_select "select[name='repair_update[repair_request_id]'] option[selected][value='#{request.id}']"
    assert_select "select[name='repair_update[author_id]'] option[selected][value='#{author.id}']"
  end

  test "create rejects a student author with a field-level error" do
    attributes = valid_update_attributes.merge(author_id: users(:lin).id)

    assert_no_difference("RepairUpdate.count") do
      post repair_updates_path, params: { repair_update: attributes }
    end

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_update_form"
    assert_select ".form-errors", text: /Author must be a staff member/
    assert_select "#repair_update_author_error", text: /Author must be a staff member/
    assert_select "select[name='repair_update[author_id]'][aria-invalid='true']"
  end

  test "create rejects unknown request and author ids with field-level errors" do
    [ 999_999, "abc" ].each do |bad_id|
      attributes = valid_update_attributes.merge(repair_request_id: bad_id, author_id: bad_id)

      assert_no_difference("RepairUpdate.count") do
        post repair_updates_path, params: { repair_update: attributes }
      end

      assert_response :unprocessable_entity
      assert_select "#repair_update_repair_request_error", text: /must exist/
      assert_select "#repair_update_author_error", text: /must exist/
      assert_select "select[name='repair_update[repair_request_id]'][aria-invalid='true']"
      assert_select "select[name='repair_update[author_id]'][aria-invalid='true']"
    end
  end

  test "update saves a changed note and redirects to the request progress history" do
    note = repair_updates(:drain_scheduled)

    patch repair_update_path(note), params: {
      repair_update: {
        repair_request_id: note.repair_request_id,
        author_id: note.author_id,
        body: "Plumber visited this morning and unblocked the drain."
      }
    }

    assert_response :found
    assert_redirected_to repair_request_path(note.repair_request_id, anchor: "repair_updates")
    assert_equal "Plumber visited this morning and unblocked the drain.", note.reload.body

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair note was updated."
    assert_select "#repair_updates .note-body", text: /Plumber visited this morning/
  end

  test "update returns 422 with field errors and leaves the stored note unchanged" do
    note = repair_updates(:drain_scheduled)

    patch repair_update_path(note), params: {
      repair_update: {
        repair_request_id: note.repair_request_id,
        author_id: users(:lin).id,
        body: ""
      }
    }

    assert_response :unprocessable_entity
    assert_select "turbo-frame#repair_update_form"
    assert_select ".form-errors", text: /Body can't be blank/
    assert_select ".form-errors", text: /Author must be a staff member/
    assert_select "#repair_update_body_error", text: /Body can't be blank/
    assert_select "#repair_update_author_error", text: /Author must be a staff member/
    assert_select "select[name='repair_update[repair_request_id]'] option[selected][value='#{note.repair_request_id}']"

    note.reload
    assert_equal "Plumber scheduled for tomorrow at 09:00.", note.body
    assert_equal users(:wang), note.author
  end

  test "failed edit keeps the entered request selected and Cancel returns to the original parent" do
    note = repair_updates(:drain_scheduled)
    original_parent_id = note.repair_request_id
    other_request = repair_requests(:sparking_socket)

    patch repair_update_path(note), params: {
      repair_update: {
        repair_request_id: other_request.id,
        author_id: users(:wang).id,
        body: ""
      }
    }

    assert_response :unprocessable_entity
    assert_select "#repair_update_body_error", text: /Body can't be blank/
    assert_select "select[name='repair_update[repair_request_id]'] option[selected][value='#{other_request.id}']"
    assert_select "turbo-frame#repair_update_form a[data-turbo-frame='_top'][href='#{repair_request_path(original_parent_id, anchor: 'repair_updates')}']", text: "Cancel"
    assert_equal original_parent_id, note.reload.repair_request_id
  end

  test "missing notes return 404 for show, edit, update and delete" do
    get repair_update_path(999_999)
    assert_response :not_found

    get edit_repair_update_path(999_999)
    assert_response :not_found

    patch repair_update_path(999_999), params: { repair_update: { body: "Nobody" } }
    assert_response :not_found

    delete repair_update_path(999_999)
    assert_response :not_found
  end

  test "destroy deletes only the note and redirects to the request progress history" do
    note = repair_updates(:drain_scheduled)
    parent = note.repair_request

    assert_difference("RepairUpdate.count", -1) do
      delete repair_update_path(note)
    end

    assert_response :found
    assert_redirected_to repair_request_path(parent.id, anchor: "repair_updates")
    assert RepairRequest.exists?(parent.id)

    follow_redirect!
    assert_response :success
    assert_select "#flash .flash-notice", text: "Repair note was deleted."
    assert_select "#repair_updates .note-body", count: 0
  end

  test "destroy with stream=list refreshes the notes frame and flash" do
    note = repair_updates(:ladder_fixed)
    liu = users(:liu)

    assert_difference("RepairUpdate.count", -1) do
      delete repair_update_path(note),
             params: { stream: "list", author_id: liu.id, sort: "newest", page: 1 },
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action='update'][target='repair_updates_list']", count: 1
    assert_select "turbo-stream[action='replace'][target='flash']", count: 1
    assert_select "turbo-stream[target='flash'] .flash-notice", text: "Repair note was deleted."
    assert_select "turbo-stream[target='repair_updates_list'] .empty-state", text: /No repair notes match this view\./
    assert_select "turbo-stream[target='repair_updates_list'] select[name='author_id'] option[selected][value='#{liu.id}']"
  end

  test "destroy without stream=list falls back to a redirect for a Turbo Stream request" do
    note = repair_updates(:ladder_fixed)

    assert_difference("RepairUpdate.count", -1) do
      delete repair_update_path(note), headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end

    assert_response :found
    assert_redirected_to repair_request_path(note.repair_request_id, anchor: "repair_updates")
  end

  test "request detail exposes add, view, edit and delete controls for repair notes" do
    note = repair_updates(:drain_scheduled)
    request = repair_requests(:blocked_drain)

    get repair_request_path(request)

    assert_response :success
    assert_select "a[href='#{new_repair_update_path(repair_request_id: request.id)}']", text: /Add repair note/
    assert_select "#repair_updates #repair_update_#{note.id}"
    assert_select "#repair_updates a[href='#{repair_update_path(note)}']", text: "View note"
    assert_select "#repair_updates a[href='#{edit_repair_update_path(note)}']", text: "Edit"
    assert_select "#repair_updates form[action='#{repair_update_path(note)}'] input[name='_method'][value='delete']"
  end

  test "request detail without notes offers a prefilled link to add the first note" do
    request = repair_requests(:sparking_socket)

    get repair_request_path(request)

    assert_response :success
    assert_select "#repair_updates .empty-state a[href='#{new_repair_update_path(repair_request_id: request.id)}']", text: "Add the first repair note"
  end
end
