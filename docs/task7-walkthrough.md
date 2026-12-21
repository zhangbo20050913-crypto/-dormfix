# DormFix Task 7 — Client Development Walkthrough

- **Track:** B — Rails + Turbo (single server-rendered Rails application)
- **Author:** Zhang Bo
- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **Walkthrough date:** 2026-12-21
- **Browser:** Chrome 158 (desktop 1440 px and mobile 390 px viewports)

This document is the Task 7 client guide: the implemented screens with screenshots, how to run the
client against the server, and the recorded manual walkthrough of every core user story. The
automated equivalents are the server tests (`bin/rails test`) and the real headless-Chrome system tests
(`bin/rails test:system`); captured runs are in [`task7-test-run.txt`](task7-test-run.txt) and
[`system-test-run.txt`](system-test-run.txt).

## Client structure

DormFix keeps the **Rails + Turbo** approach committed in Task 5.

- **Routing:** Rails routes render the list, detail, create and edit screens for both resources. There
  is no client-side router or separate SPA. `GET /` and `GET /repair_requests`, `/repair_requests/:id`,
  `/repair_requests/new`, `/repair_requests/:id/edit`, `/repair_updates`, `/repair_updates/:id`,
  `/repair_updates/new`, `/repair_updates/:id/edit` cover the screens.
- **One channel to the server:** Rails controllers and server-rendered HTML/Turbo Streams. Nothing in
  the browser issues hand-written `fetch` requests or parses JSON; the two Stimulus controllers only
  manage form validation and Turbo event feedback. Filter/sort/pagination and delete requests are
  standard GET forms and Rails delete forms handled by Turbo.
- **One source of truth:** server-rendered pages, frames and streams. No duplicate client-side store.
  Frames are refreshed from server HTML; successful mutations use Turbo redirects and the delete
  stream uses `destroy.turbo_stream.erb` templates.
- **Progressive enhancement:** every form and link works as normal HTML without JavaScript. With
  JavaScript enabled, `form_validation_controller.js` adds client-side checks and
  `app_feedback_controller.js` adds submit locking, loading feedback, readable error recovery and
  focus restoration. Server-side validation remains authoritative.

## Implemented screens

### 1. Repair requests list — `/` and `/repair_requests`

![Repair requests list](screenshots/01-repair-requests-list.png)

- Summary counters (total, open, in progress, resolved, cancelled).
- `repair_requests_list` Turbo Frame with **Status** and **Priority** filters, **Order**
  (`newest`/`oldest`), `Apply filters`, `Clear`, up to five cards per page and `Previous`/`Next`
  pagination. Filter, sort and page values are query parameters and update the browser URL with
  `data-turbo-action="advance"` while replacing only the frame (no full page reload).
- Each card shows status, priority, category, room, requester, assignee, note count and the report date,
  with `View`, `Edit` and `Delete` actions. Delete asks for confirmation and updates the list, counters
  and flash in place via Turbo Stream when `stream=list` is sent.
- Loading state: while the frame is busy Turbo sets `aria-busy="true"`; the visible
  `.frame-loading` status message and spinner appear and the list is dimmed. Empty filter results render
  an `.empty-state` with a link to clear the filter.
- A failed frame request shows the global readable error panel with a **Retry** button; a successful
  retry refreshes the frame and restores focus.

### 2. Repair request detail — `/repair_requests/:id`

![Repair request detail](screenshots/02-repair-request-detail.png)

Shows the record together with its related data: status/priority/category chips, title, full
description, room, requester, assignee, reported and updated timestamps, and the chronological list of
related staff-authored repair notes (author, time, body). Actions: `Edit request`, `Delete request`
(confirmation required), and in the notes section `+ Add repair note`, plus `View note`, `Edit` and
`Delete` for each related note. A request with no notes shows an empty state with an add link.

### 3. Repair request form — `/repair_requests/new` and `/repair_requests/:id/edit`

![New repair request form with client-side validation errors](screenshots/03-repair-request-validation.png)

The form lives inside the `repair_request_form` Turbo Frame. It has labelled controls for Title, Room,
Category, Reported by (students only), Assigned to (staff only, optional), Priority, Status and
Description. `form_validation_controller.js` validates required fields (including whitespace-only input)
and length constraints on the client, places field-specific `.client-error` messages beside the
offending fields, sets `aria-invalid` / `aria-describedby` and focuses the first invalid field. Server
validation errors (for example a domain rule that cannot be checked client-side) appear in the same
place as `.field-error[data-server-error]` on the re-rendered form with all entered values retained.
While a submission is in flight the submit button is disabled and its label changes to `Saving…`;
success redirects to the detail page with a visible flash confirmation.

### 4. Repair notes list — `/repair_updates`

![Repair notes list](screenshots/04-repair-notes-list.png)

Same frame-based list pattern as requests using `repair_updates_list`: **Written by** staff filter,
**Order**, `Apply filters`, `Clear`, pagination, URL query sync and a loading indicator. Cards show
author, time, parent request link, note body, `View note`, `Edit` and a confirmed in-place `Delete`.

### 5. Repair note form — `/repair_updates/new` and `/repair_updates/:id/edit`

![New repair note form with prefilled request](screenshots/05-repair-note-form.png)

Inside the `repair_update_form` frame: a required Repair request select (prefilled from
`?repair_request_id=` when coming from a request detail page), a required staff-only Written by select,
and a Repair note textarea. It shares the same client validation, server-error rendering, in-flight
submit lock, `Saving…` state and flash confirmation as the request form.

### 6. Repair note detail — `/repair_updates/:id`

![Repair note detail](screenshots/06-repair-note-detail.png)

Shows the note in context with its related records: note body, author (staff), parent repair request
link, written and updated times, and `Edit note` / `Delete note` actions (delete asks for
confirmation and returns to the request with a flash).

### 7. Loading and error/retry states

![Error panel with readable message and Retry button](screenshots/07-error-retry.png)

![List frame loading state while refreshing](screenshots/09-loading-state.png)

- **Loading:** the list frames expose `aria-busy="true"` during a refresh and show
  `Updating repair requests…` / `Updating repair notes…` plus a spinner. Submit buttons are disabled
  while a request is in flight and use `Saving…` / `Applying…` labels.
- **Error:** network failures, server 5xx responses and missing-frame responses show the single
  `#app-error-panel` (`role="alert"`) with a human-readable message, a **Retry** button and focus moved
  to the panel. Retry re-submits the failed form, re-visits the failed link or retries the frame, and
  the form/inputs or previous frame content remain intact in the meantime. A missing-frame response
  retries as a top-level navigation so it cannot loop on the same missing frame. Validation `422`
  responses are shown as field errors, not as the global network error panel.
- **Empty:** both lists and the request notes section render explicit `.empty-state` messages.

### 8. Responsive mobile layout — 390 px viewport

![Repair requests list on a 390 px viewport](screenshots/08-mobile-repair-requests.png)

At 390 px the brand sits on its own row and the navigation/CTA stays in one row beneath it; cards, filters, forms,
detail panels and notes stack in a single column, and the page has no horizontal overflow. The
headless-Chrome system tests also exercise the core flows in the same browser engine; the mobile
screenshots were checked at 390×844 with `innerWidth = documentScrollWidth = 390`.

## How to run the client against the server

Prerequisites are in the main [README](../README.md#prerequisites): Ruby 4.0.10, Node.js 26.15.0 with
npm, and the `sqlite3` gem. No separate client server or API process exists.

```bash
git clone https://github.com/zhangbo20050913-crypto/-dormfix.git dormfix
cd dormfix
bundle install
npm ci
bin/rails db:setup
bin/dev
```

Open <http://127.0.0.1:3000> (or `/repair_requests`). `bin/dev` runs the Rails server and the esbuild
watcher; alternatively run `npm run build -- --watch=forever` and `bin/rails server` in two terminals.
On Windows PowerShell use `ruby bin/rails ...` for the binstubs, or run `bin/dev` from Git Bash/WSL.
Seed accounts are already in the database; there is no sign-in screen in Tasks 5–7.

Run the automated checks:

```bash
bin/rails test              # server: 80 runs, 703 assertions
npm run build               # ensure current JS is in app/assets/builds before system tests
bin/rails test:system       # real Headless Chrome: 11 runs, 144 assertions
bin/rubocop
bin/brakeman --no-pager
```

The system tests require Chrome and a matching ChromeDriver (Selenium Manager resolves them). They
run serially against the SQLite test database. If assets changed, run `npm run build` before
`bin/rails test:system`; `bin/dev` rebuilds the bundle on change during development.

## Manual walkthrough record

Method: after `bin/rails db:setup`, the app was opened in Chrome against the development server and each
user story was exercised through the actual screens above. The form validation, assignment, status
change, and cancellation are also covered by the headless-Chrome system tests in
`test/system/dormfix_client_flow_test.rb`. Observed results:

| User story | Screen | Action | Expected outcome | Observed result |
| --- | --- | --- | --- | --- |
| US1 — Student submits a repair request | New repair request form (`/repair_requests/new`) | Click `Create repair request` with an empty form | Client validation stops submission, shows required messages next to Title, Room, Reported by and Description, focuses Title; no request is created | **PASS** — four inline errors shown; focus on `#repair_request_title`; URL stayed `/repair_requests/new`; request count unchanged (screenshot 03) |
| US1 — Student submits a repair request | New repair request form → request detail | Enter Title/Room/Category/Requester/Assignee/Priority/Description and click `Create repair request` | Button disabled with `Saving…` while in flight; success flash; redirected to detail showing the new request | **PASS** — button was `Saving…` + disabled during a delayed POST; flash “Repair request was created.”; detail showed all entered values (Chrome system test) |
| US1 — Student submits a repair request | New form with server-side domain error | Submit a payload that passes client checks but violates a server rule (e.g. `assignee_id` forged as a student, or title blank with `required` removed) | `422` re-rendered form with the field error beside the offending control, entered values retained; no generic network panel | **PASS** — `#repair_request_assignee_error` / `#repair_request_title_error[data-server-error]`, other values kept, URL stayed on the form |
| US2 — Staff filters by status and priority | Repair requests list (`/repair_requests`) | Select Status=`open`, Priority=`urgent`, Order=`oldest`; click `Apply filters` | Only matching requests appear; controls reflect the selection; URL query carries the filters/sort; only the list frame changes | **PASS** — one card `Desk lamp socket sparks`; URL query contained `status=open`, `priority=urgent`, `sort=oldest`; window marker preserved (no full reload); loading message and dimmed list shown while slow request was in flight (screenshot 09) |
| US2 — Staff assigns an urgent request | Repair request edit (`/repair_requests/:id/edit`) | Assign to `Wang Fang`, set Status=`in_progress`, click `Save changes` | Flash confirms update; detail shows assignee Wang Fang and status In progress | **PASS** — flash “Repair request was updated.”; detail chip `In progress`; Assigned to `Wang Fang` |
| US2 — Staff reads the queue | Repair requests list | Use pagination `Next →` / `Previous` / `Clear`; delete from the list with confirmation | Frame updates in place without full reload; URL/page state updates; delete removes the card and refreshes counters/flash; frames stay usable | **PASS** — pagination and Clear updated only the frame and URL (marker kept, focus restored); delete confirmation removed card, updated totals/counters and focused the flash; system test passes with 6 records for page 2 |
| US3 — Student edits or cancels own open request | Repair request edit | Change Status from Open to `cancelled`; click `Save changes` | Update accepted; detail shows status Cancelled and confirmation flash | **PASS** — flash “Repair request was updated.”; status chip `Cancelled`; filtered queue no longer includes it as open |
| US3 — Student follows repair notes | Repair request detail | Open a request with notes; inspect notes list; click `+ Add repair note`; submit blank/valid; edit and delete the note | Detail shows related notes with author/time/body; blank note gets client validation; valid note appears; edit updates body; delete confirmation removes it and flashes; request remains | **PASS** — seeded request shows Wang Fang note; new note form prefilled request; blank note produced `Repair note is required.`; valid note and edit/delete each produced the appropriate flash and updated detail (screenshots 02, 05, 06; system test) |
| US3 — Student removes a request | Repair request detail | Click `Delete request` and confirm | Confirmation dialog appears; on confirm request and its notes are deleted; redirect to queue with flash | **PASS** — `accept_confirm` completed the delete; flash “Repair request was deleted.”; request gone from list and database; no notes remain |
| Supporting flow — Read, filter and manage repair notes | Repair notes list (`/repair_updates`) | Filter by Written by=`Liu Qiang`; inspect note; delete from list and confirm | Frame filters to matching notes, URL carries `author_id`; delete removes note in place and shows empty state with filter preserved | **PASS** — one Liu Qiang note shown; after confirmed delete empty state `No repair notes match this view.`, `author_id` stayed selected, frame and flash remained; system test passes |
| Supporting flow — Error recovery | Repair requests list / request form | Simulate failed frame GET, missing-frame navigation and server 500 on form submit; click `Retry` | Readable message in `#app-error-panel`, focus on panel, submit controls usable, data preserved; Retry completes the request successfully | **PASS** — network message shown with Retry; retry loaded filtered card and restored focus; 500-retry created the request; missing-frame retry navigated to the full page instead of looping (screenshot 07) |
| Supporting flow — Responsive and keyboard use | All screens at desktop 1440 px and mobile 390 px | Tab through controls, use filters, forms and confirm dialogs | Visible focus styles, labelled controls, semantic headings/landmarks, no horizontal overflow or console errors/warnings | **PASS** — focus-visible styles, `aria-invalid`/`aria-describedby`, `aria-busy` loading state, flash focus, 390 px `innerWidth = documentScrollWidth = 390`; normal Chrome flows produced no `SEVERE`/`WARNING` browser logs (screenshot 08) |

### Automated coverage for the walkthrough

- `test/system/dormfix_client_flow_test.rb` — 11 real headless-Chrome flows, 144 assertions: frame
  filtering/priority/sort/pagination/Clear, loading state, full request CRUD with client validation and
  in-flight submit lock, server `422` field errors with retained input, request notes CRUD from the
  detail page, in-place Turbo Stream deletes for requests and notes, failed-frame retry, server-500
  retry, missing-frame full-page retry, and normal-flow browser console log assertion.
- `test/integration/repair_requests_test.rb`, `test/integration/repair_updates_test.rb`,
  `test/models/*_test.rb` — 80 server tests / 703 assertions covering every route, strong parameters,
  model validations, pagination/filter/sort edge cases, Frame/Stream markup, eager loading and the
  database integrity constraints.
- Captured outputs: [`task7-test-run.txt`](task7-test-run.txt) and
  [`system-test-run.txt`](system-test-run.txt). The concise Teams-ready summary is
  [`task7-submission.md`](task7-submission.md).
