require "application_system_test_case"

class DormFixClientFlowTest < ApplicationSystemTestCase
  test "filters, sorts and paginates repair requests in the frame without a full reload" do
    2.times do |index|
      RepairRequest.create!(
        requester: users(:lin),
        title: index.zero? ? "Older archive probe" : "Newer archive probe",
        room: "Z1-10#{index}",
        category: :other,
        description: "Fixture for checking the second page of the queue.",
        priority: :low,
        status: :cancelled,
        created_at: (30 - index).days.ago,
        updated_at: (30 - index).days.ago
      )
    end

    visit repair_requests_path

    assert_selector "turbo-frame#repair_requests_list article.request-card", count: 5
    assert_selector ".pagination-current", text: "Page 1 of 2"
    assert_equal "object", evaluate_script("typeof window.Turbo")

    page.execute_script("window.__task7FrameMarker = 'same-document'")

    within("turbo-frame#repair_requests_list") do
      click_link "Next →"
    end

    assert_selector ".pagination-current", text: "Page 2 of 2"
    assert_selector "article.request-card", count: 1
    assert_text "Older archive probe"
    assert_includes page.current_url, "page=2"
    assert_equal "same-document", evaluate_script("window.__task7FrameMarker")
    assert_selector "#status:focus"

    select "Open", from: "Status"
    select "Urgent", from: "Priority"
    select "Oldest first", from: "Order"
    click_button "Apply filters"

    assert_selector "article.request-card", count: 1
    assert_selector "article.request-card h3", text: "Desk lamp socket sparks"
    assert_selector "select#status option[selected][value='open']"
    assert_selector "select#priority option[selected][value='urgent']"
    assert_selector "select#sort option[selected][value='oldest']"
    assert_includes page.current_url, "priority=urgent"
    assert_includes page.current_url, "status=open"
    assert_includes page.current_url, "sort=oldest"
    assert_equal "same-document", evaluate_script("window.__task7FrameMarker")
    assert_selector "turbo-frame#repair_requests_list select:focus"

    within("turbo-frame#repair_requests_list") do
      click_link "Clear"
    end

    assert_selector "article.request-card", count: 5
    assert_selector ".pagination-current", text: "Page 1 of 2"
    assert_equal "same-document", evaluate_script("window.__task7FrameMarker")
    assert_equal repair_requests_path, URI.parse(page.current_url).path
  end

  test "list frame exposes a visible loading state while refreshing" do
    visit repair_requests_path

    page.execute_script <<~JS
      window.__originalFetch = window.fetch;
      window.fetch = async function(input, init) {
        const url = typeof input === "string" ? input : input.url;
        if (url.includes("/repair_requests") && url.includes("status=")) {
          await new Promise((resolve) => setTimeout(resolve, 900));
        }
        return window.__originalFetch(input, init);
      };
    JS

    select "In progress", from: "Status"
    click_button "Apply filters"

    assert_selector "turbo-frame#repair_requests_list[aria-busy='true']"
    assert_selector "turbo-frame#repair_requests_list .frame-loading",
                    text: "Updating repair requests…", visible: :visible
    assert_selector "article.request-card", count: 1
    assert_selector "article.request-card h3", text: "Shower drain is blocked"
    assert_no_selector ".request-error:not([hidden])"
  end

  test "creates, edits and deletes a repair request with client validation, submit lock and confirmation" do
    visit repair_requests_path
    click_link "+ New request"
    assert_current_path new_repair_request_path
    assert_equal "object", evaluate_script("typeof Stimulus")

    click_button "Create repair request"

    assert_current_path new_repair_request_path
    assert_selector "p.client-error[data-client-error-for='repair_request_title']", text: "Title is required."
    assert_selector "p.client-error[data-client-error-for='repair_request_room']", text: "Room is required."
    assert_selector "p.client-error[data-client-error-for='repair_request_requester_id']", text: "Reported by is required."
    assert_selector "#repair_request_title[aria-invalid='true']"
    assert_selector "#repair_request_title:focus"
    assert_equal 4, RepairRequest.count

    fill_in "Title", with: "Task 7 leaky tap"
    assert_no_selector "p.client-error[data-client-error-for='repair_request_title']"
    fill_in "Room", with: "A2-105"
    select "Plumbing", from: "Category"
    select "Lin Xiaoyu", from: "Reported by"
    select "Wang Fang", from: "Assigned to"
    select "Urgent", from: "Priority"
    fill_in "Description", with: "The shared kitchen tap drips continuously."

    page.execute_script <<~JS
      window.__task7DriveMarker = "same-document";
      window.__originalFetch = window.fetch;
      window.fetch = async function(input, init) {
        const method = (init && init.method) || (input instanceof Request ? input.method : "GET");
        if (String(method).toUpperCase() === "POST") await new Promise((resolve) => setTimeout(resolve, 800));
        return window.__originalFetch(input, init);
      };
    JS

    click_button "Create repair request"
    assert_button "Saving…", disabled: true
    assert_selector "#flash .flash-notice", text: "Repair request was created."

    request = RepairRequest.find_by!(title: "Task 7 leaky tap")
    assert_current_path repair_request_path(request)
    assert_text "Task 7 leaky tap"
    assert_equal "same-document", evaluate_script("window.__task7DriveMarker")
    wait_for_turbo_idle

    click_link "Edit request"
    assert_current_path edit_repair_request_path(request)
    fill_in "Title", with: "Task 7 leaky tap (fixed)"
    select "Resolved", from: "Status"
    click_button "Save changes"

    assert_selector "#flash .flash-notice", text: "Repair request was updated."
    assert_text "Task 7 leaky tap (fixed)"
    assert_equal "same-document", evaluate_script("window.__task7DriveMarker")
    wait_for_turbo_idle

    accept_confirm do
      click_button "Delete request"
    end

    assert_current_path repair_requests_path
    assert_selector "#flash .flash-notice", text: "Repair request was deleted."
    assert_no_text "Task 7 leaky tap (fixed)"
    assert_nil RepairRequest.find_by(id: request.id)
    assert_selector "turbo-frame#repair_requests_list"
    assert_equal "same-document", evaluate_script("window.__task7DriveMarker")
  end

  test "server validation errors render beside the field and keep the entered values" do
    request = repair_requests(:blocked_drain)
    visit edit_repair_request_path(request)

    assert_field "Room", with: request.room
    page.execute_script("document.querySelector('#repair_request_title').removeAttribute('required')")
    fill_in "Title", with: ""
    click_button "Save changes"

    assert_current_path edit_repair_request_path(request)
    assert_selector "p#repair_request_title_error.field-error[data-server-error='true']", text: "Title can't be blank"
    assert_selector "#repair_request_title[aria-invalid='true']"
    assert_no_selector "p.client-error[data-client-error-for='repair_request_title']"
    assert_field "Room", with: request.room
    assert_field "Description", with: request.description
    assert_equal "Shower drain is blocked", request.reload.title
  end

  test "adds, edits and deletes repair notes from the request detail page" do
    request = repair_requests(:blocked_drain)
    visit repair_request_path(request)

    assert_text "Plumber scheduled for tomorrow at 09:00."
    click_link "+ Add repair note"

    assert_current_path new_repair_update_path(repair_request_id: request.id)
    assert_includes page.current_url, "repair_request_id=#{request.id}"
    assert_selector "select#repair_update_repair_request_id option[selected]", text: /Shower drain is blocked/

    click_button "Add repair note"
    assert_selector "p.client-error[data-client-error-for='repair_update_body']", text: "Repair note is required."
    assert_selector "p.client-error[data-client-error-for='repair_update_author_id']", text: "Written by is required."

    select "Wang Fang", from: "Written by"
    fill_in "Repair note", with: "Task 7 technician verified the drain."
    page.execute_script("window.__task7NoteMarker = 'same-document'")
    click_button "Add repair note"

    assert_selector "#flash .flash-notice", text: "Repair note was added."
    note = RepairUpdate.find_by!(body: "Task 7 technician verified the drain.")
    assert_current_path repair_request_path(request)
    assert_selector "#repair_update_#{note.id} .note-body", text: "Task 7 technician verified the drain."
    assert_equal "same-document", evaluate_script("window.__task7NoteMarker")
    wait_for_turbo_idle

    within("#repair_update_#{note.id}") do
      click_link "Edit"
    end

    assert_current_path edit_repair_update_path(note)
    fill_in "Repair note", with: "Task 7 technician confirmed the drain is clear."
    click_button "Save changes"

    assert_selector "#flash .flash-notice", text: "Repair note was updated."
    assert_selector "#repair_update_#{note.id} .note-body", text: "Task 7 technician confirmed the drain is clear."
    assert_equal "same-document", evaluate_script("window.__task7NoteMarker")
    wait_for_turbo_idle

    accept_confirm do
      within("#repair_update_#{note.id}") do
        click_button "Delete"
      end
    end

    assert_current_path repair_request_path(request)
    assert_selector "#flash .flash-notice", text: "Repair note was deleted."
    assert_no_text "Task 7 technician confirmed the drain is clear."
    assert_nil RepairUpdate.find_by(id: note.id)
  end

  test "deletes a repair request from its list frame with a stream and keeps the frame scoped" do
    request = repair_requests(:duplicate_wifi)
    visit repair_requests_path

    assert_selector "article.request-card", count: 4
    page.execute_script("window.__task7StreamMarker = 'same-document'")

    accept_confirm do
      within("#repair_request_#{request.id}") do
        click_button "Delete"
      end
    end

    assert_selector "#flash .flash-notice", text: "Repair request was deleted."
    assert_selector "#flash .flash-notice:focus"
    assert_no_text "Wi-Fi drops every evening (duplicate)"
    assert_selector "article.request-card", count: 3
    assert_selector ".stat-total dd", text: "3"
    assert_selector "turbo-frame#repair_requests_list"
    assert_selector "form[data-turbo-frame='repair_requests_list']"
    assert_equal "same-document", evaluate_script("window.__task7StreamMarker")
    assert_nil RepairRequest.find_by(id: request.id)
  end

  test "repair notes list filters in its frame and deletes a note in place with confirmation" do
    note = repair_updates(:ladder_fixed)
    liu = users(:liu)
    visit repair_updates_path

    assert_selector "article.note-card", count: 2
    page.execute_script("window.__task7NotesStreamMarker = 'same-document'")
    select "Liu Qiang", from: "Written by"
    click_button "Apply filters"

    assert_selector "article.note-card", count: 1
    assert_text "Replaced two missing bolts and tightened the frame."
    assert_includes page.current_url, "author_id=#{liu.id}"
    assert_equal "same-document", evaluate_script("window.__task7NotesStreamMarker")
    assert_selector "turbo-frame#repair_updates_list select:focus"

    accept_confirm do
      within("#repair_update_#{note.id}") do
        click_button "Delete"
      end
    end

    assert_selector "#flash .flash-notice", text: "Repair note was deleted."
    assert_selector ".empty-state", text: /No repair notes match this view\./
    assert_no_text "Replaced two missing bolts and tightened the frame."
    assert_includes page.current_url, "author_id=#{liu.id}"
    assert_selector "turbo-frame#repair_updates_list"
    assert_selector "select#author_id option[selected][value='#{liu.id}']"
    assert_equal "same-document", evaluate_script("window.__task7NotesStreamMarker")
    assert_nil RepairUpdate.find_by(id: note.id)
  end

  test "failed frame request shows a readable message and retry completes the update" do
    visit repair_requests_path
    assert_selector "article.request-card", count: 4

    page.execute_script <<~JS
      window.__originalFetch = window.fetch;
      window.fetch = function(input, init) {
        const url = typeof input === "string" ? input : input.url;
        if (url.includes("/repair_requests?") && !window.__task7FailedFilter) {
          window.__task7FailedFilter = true;
          return Promise.reject(new TypeError("Simulated network failure"));
        }
        return window.__originalFetch(input, init);
      };
    JS

    select "In progress", from: "Status"
    click_button "Apply filters"

    assert_selector ".request-error:not([hidden])", text: /could not reach the server/i
    assert_button "Apply filters", disabled: false
    assert_selector "article.request-card", count: 4

    click_button "Retry"
    assert_selector "article.request-card", count: 1
    assert_selector "article.request-card h3", text: "Shower drain is blocked"
    assert_no_selector ".request-error:not([hidden])"
    assert_includes page.current_url, "status=in_progress"
    assert_selector "#status:focus"
  end

  test "server error keeps the form intact and retry creates the repair request" do
    visit new_repair_request_path
    fill_in "Title", with: "Task 7 retry request"
    fill_in "Room", with: "D2-202"
    select "Furniture", from: "Category"
    select "Lin Xiaoyu", from: "Reported by"
    fill_in "Description", with: "This form must survive a simulated server error."

    page.execute_script <<~JS
      window.__originalFetch = window.fetch;
      window.fetch = function(input, init) {
        const method = (init && init.method) || (input instanceof Request ? input.method : "GET");
        if (String(method).toUpperCase() === "POST" && !window.__task7FailedOnce) {
          window.__task7FailedOnce = true;
          return Promise.resolve(new Response(
            "<html><body>Server error probe</body></html>",
            { status: 500, headers: { "Content-Type": "text/html" } }
          ));
        }
        return window.__originalFetch(input, init);
      };
    JS

    click_button "Create repair request"

    assert_selector ".request-error:not([hidden])", text: /server could not complete that request/i
    assert_current_path new_repair_request_path
    assert_no_text "Server error probe"
    assert_field "Title", with: "Task 7 retry request"
    assert_field "Room", with: "D2-202"
    assert_button "Create repair request", disabled: false

    click_button "Retry"
    assert_selector "#flash .flash-notice", text: "Repair request was created."
    assert_text "Task 7 retry request"
    created = RepairRequest.find_by!(title: "Task 7 retry request")
    assert_current_path repair_request_path(created)
  end

  test "a section that cannot be loaded offers a readable message and a full-page retry" do
    visit repair_requests_path
    page.execute_script <<~JS
      const frame = document.querySelector("turbo-frame#repair_requests_list");
      const link = document.createElement("a");
      link.id = "task7-misscoped-frame-link";
      link.href = "#{new_repair_update_path}";
      link.textContent = "Mis-scoped test link";
      frame.prepend(link);
      link.click();
    JS

    assert_selector ".request-error:not([hidden])", text: /This section could not be loaded/i
    assert_current_path repair_requests_path
    assert_no_text "Content missing"

    click_button "Retry"
    assert_current_path new_repair_update_path
    assert_selector "h1", text: "Add a progress note."
    assert_no_text "Content missing"
  end

  test "normal browser flows produce no console errors or warnings" do
    browser_logs

    visit repair_requests_path
    assert_selector "article.request-card", count: 4
    select "Open", from: "Status"
    click_button "Apply filters"
    assert_selector "article.request-card", count: 1
    click_link "Desk lamp socket sparks"
    assert_selector "h1#request-title", text: "Desk lamp socket sparks"

    click_link "Edit request"
    assert_selector "turbo-frame#repair_request_form"
    wait_for_turbo_idle

    visit repair_updates_path
    assert_selector "turbo-frame#repair_updates_list"
    select "Liu Qiang", from: "Written by"
    click_button "Apply filters"
    assert_selector "article.note-card", count: 1
    click_link "View note"
    assert_selector "h1#note-title", text: /Bunk bed ladder is loose/
    wait_for_turbo_idle

    serious_logs = browser_logs.select { |entry| %w[SEVERE WARNING].include?(entry.level) }
    assert_empty serious_logs, serious_logs.map { |entry| "#{entry.level}: #{entry.message}" }.join("\n")
  end

  private

  def browser_logs
    page.driver.browser.logs.get(:browser)
  end

  def wait_for_turbo_idle
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + Capybara.default_max_wait_time
    loop do
      busy = evaluate_script(<<~JS)
        document.documentElement.getAttribute("aria-busy") === "true" ||
          Boolean(document.querySelector("turbo-frame[aria-busy='true']"))
      JS
      break unless busy
      raise "Turbo did not become idle" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      sleep 0.05
    end
  end
end
