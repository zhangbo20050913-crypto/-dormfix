# DormFix — Dormitory Repair Request Desk

DormFix is a small full-stack Rails application for reporting and tracking dormitory repairs.
Broken sockets, blocked showers and loose furniture are normally reported in group chats or on paper,
where requests get lost and students cannot see what is happening. DormFix keeps every request in one
shared queue so students can follow their reports and residence staff can triage, assign and resolve them.

This repository contains the complete **Task 5 — Topic Selection and Project Setup** foundation,
the **Task 6 — Database Structure and Route Contract** server-side implementation, and the
**Task 7 — Client Development** interface, finalized as the **Task 8 — Final Project Submission**
for Zhang Bo. It uses **Track B (Rails + Turbo)**: both
public resources have full CRUD through server-rendered pages, Turbo Frames and Turbo Streams, with
client-side validation, loading/error/retry feedback and responsive styling around the server HTML.

- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **One-page project brief (Task 5):** [`docs/project-brief.md`](docs/project-brief.md) ([printable PDF](docs/project-brief.pdf))
- **Task 6 data model:** [`docs/data-model.md`](docs/data-model.md) · ER diagram [`docs/er-diagram.png`](docs/er-diagram.png) / [`docs/er-diagram.svg`](docs/er-diagram.svg)
- **Task 6 route contract:** [`docs/route-contract.md`](docs/route-contract.md)
- **Task 7 client walkthrough (screens, screenshots, manual user-story walkthrough):** [`docs/task7-walkthrough.md`](docs/task7-walkthrough.md)
- **Task 7 submission summary (screens + screenshots + run instructions):** [`docs/task7-submission.md`](docs/task7-submission.md)
- **Task 8 final submission status and checklist:** [`docs/task8-submission.md`](docs/task8-submission.md)
- **Task 8 walkthrough voiceover script and shot list:** [`docs/task8-video-script.md`](docs/task8-video-script.md)
- **Task 8 walkthrough video (unlisted YouTube):** <https://youtu.be/QZLJMTR8y_Y>
- **Screenshots:** [`docs/screenshots/`](docs/screenshots/)
- **Test run output:** Task 6 [`docs/test-run.txt`](docs/test-run.txt) · Task 7 server [`docs/task7-test-run.txt`](docs/task7-test-run.txt) · Task 7 Headless Chrome [`docs/system-test-run.txt`](docs/system-test-run.txt)
- **Author:** Zhang Bo

## Stack

**Chosen frontend approach (kept for the rest of the course): Rails + Turbo.**

- Ruby on Rails 8.1 in the default full-stack (non-API) mode, with **Hotwire** — Turbo Drive/Frames/Streams and Stimulus.
- One Rails application: there is no separate `backend/` or `frontend/` SPA and no JSON API.
- JavaScript is bundled by `jsbundling-rails` with **esbuild** from npm; pages include the compiled module through Propshaft.
- SQLite for development and test; Minitest integration/model tests.
- Why Turbo: DormFix is a form- and list-heavy CRUD desk. Server-rendered pages with Turbo Frames/Streams fit it better than a separate SPA: one app, one server process to run, no CORS or duplicated client state, and the fastest path to a reproducible clean-clone setup.

## Task 7 client implementation

The client is the Rails + Turbo UI in this single application — no separate SPA, client router or
hand-written JSON parsing. The Task 7 additions are:

- **Client-side validation** (`form_validation_controller.js`): required/whitespace and length checks
  show field-specific `.client-error` messages next to inputs, set `aria-invalid` /
  `aria-describedby` and focus the first invalid control. Server validation remains authoritative and
  its `422` field errors are shown in the same place with entered values kept.
- **In-flight submit lock:** submit buttons are disabled while a request is in flight and show
  `Saving…` (record forms) or `Applying…` (filter forms); they are restored on success or failure.
- **Unified Turbo feedback** (`app_feedback_controller.js`): network failures, server `5xx` responses
  and missing-frame responses show one readable `#app-error-panel` (`role="alert"`) with a working
  **Retry** button; the failed form or previous frame content stays intact. Validation `422`
  responses are not misclassified as network errors.
- **Loading, empty and error states:** list frames expose `aria-busy="true"` with a visible
  `Updating repair requests…` / `Updating repair notes…` spinner state; empty lists and empty note
  history have explicit empty-state messages.
- **URL-synced, frame-scoped lists:** filters, priority, sort and page changes submit via query
  parameters with `data-turbo-action="advance"`; only the list frame is replaced (no full page
  reload), browser history/URL reflects the view, and focus returns to a filter control. Repair
  request filters are **Status + Priority + Order**; repair note filters are **Written by + Order**.
- **Accessible details:** labelled controls, semantic headings/landmarks, visible `:focus-visible`
  styles, flash messages that receive focus after streamed deletes, skip link, reduced-motion spinner
  treatment and a single-column 390 px mobile layout without horizontal overflow.

See the [Task 7 walkthrough](docs/task7-walkthrough.md) for the short list of implemented screens with
screenshots and the recorded manual user-story walkthrough.

## Task 8 final project submission

The final repository state, pre-submission checklist and evidence are tracked in
[`docs/task8-submission.md`](docs/task8-submission.md). The application is finalized as a fresh-clone
runnable project: unused generated sample code (`hello` Stimulus controller and placeholder locale
entry) was removed, the seed data remains 4 users / 5 repair requests / 3 repair updates, and the
server plus Headless Chrome suites are green. Task 8 documentation brings together the existing
[README](#dormfix--dormitory-repair-request-desk), [project brief](docs/project-brief.md),
[ER diagram](docs/er-diagram.png), [data model](docs/data-model.md) and
[route contract](docs/route-contract.md) with the Task 7 [screenshots](docs/screenshots/) and
[walkthrough](docs/task7-walkthrough.md).

### Walkthrough video

▶ **[Watch the Task 8 walkthrough on YouTube (unlisted)](https://youtu.be/QZLJMTR8y_Y)** — 9 minutes 22 seconds, English voiceover with a live running-app demonstration.

The **9 minute 22 second English screen-recorded walkthrough** is recorded with the author's
voiceover and a live running-app demonstration, following the
[voiceover script and shot list](docs/task8-video-script.md). It follows the required order:
problem and target users → data model and ER diagram → one request flow → server contract decisions →
frontend decisions → live demonstration (including a validation error) → test suite → next
improvements. The final master is 1600×900 H.264/AAC, with the recorded voice normalized and fitted
to the screen actions. The uploaded video is unlisted: it is accessible from the link without an
access request.

## Prerequisites

| Tool | Version used / pinned | Notes |
| --- | --- | --- |
| Ruby | 4.0.10 (`.ruby-version`) | Bundler 4.0.x is expected (lockfile records Bundler 4.0.20). |
| Node.js + npm | Node 26.15.0 (`.node-version`), npm comes with Node | Required because Turbo/Stimulus/esbuild are npm packages. |
| SQLite | via the `sqlite3` gem | No separate database server is needed. |
| Git | any recent version | Needed to clone and push. |

Python is not needed. On Debian/Ubuntu CI images the generated workflow also installs `libvips` and `node-gyp`
for Rails' optional asset/test tooling.

## Getting started

The commands below use the standard `bin/rails` binstub (macOS, Linux, WSL, Git Bash).
**Windows PowerShell users:** run the binstubs through Ruby, for example `ruby bin/rails db:setup` and
`ruby bin/rails test`; see [Windows notes](#windows-notes).

### 1. Clone

```bash
git clone https://github.com/zhangbo20050913-crypto/-dormfix.git dormfix
cd dormfix
```

Cloning into the folder name `dormfix` is only for convenience; the repository name itself begins with a hyphen.

### 2. Install dependencies

```bash
bundle install
npm ci
```

Both dependency trees are locked in Git: `Gemfile.lock` and `package-lock.json`.

### 3. Create the database and load seed data

```bash
bin/rails db:setup
```

`db:setup` creates the SQLite database, loads `db/schema.rb` (including constraints, foreign keys and indexes)
and runs `db/seeds.rb`. Expected seed summary:

```text
Seeded 4 users, 5 repair requests and 3 repair updates.
```

The seeds are idempotent: running `bin/rails db:seed` again does not duplicate users, requests or repair
notes. Seed accounts are demo identities only; there is no sign-in yet. See [Database notes](#database-notes)
for rebuild details.

### 4. Run the application

The easiest way is the development process runner:

```bash
bin/dev
```

`bin/dev` uses Foreman and `Procfile.dev` to start two processes: the Rails server (`web`) and the
esbuild watcher (`js`). It listens on `http://127.0.0.1:3000` by default.

You can also run the two processes yourself, which is handy on Windows:

```bash
npm run build -- --watch=forever
bin/rails server       # PowerShell: ruby bin/rails server; add -p 3000 -b 127.0.0.1 if needed
```

`--watch=forever` keeps esbuild watching even when no interactive terminal is attached to standard input;
plain `--watch` stops when stdin closes. For a one-off build, run `npm run build` without the watch flag.

Then open:

- <http://127.0.0.1:3000/up> — Rails health check, expected HTTP 200.
- <http://127.0.0.1:3000/> or <http://127.0.0.1:3000/repair_requests> — repair request queue with filters, sorting, pagination, create/edit/delete and streamed deletion.
- <http://127.0.0.1:3000/repair_requests/new> — new repair request form; `GET /repair_requests/:id` shows a request and its notes.
- <http://127.0.0.1:3000/repair_updates> — repair notes list with author filter, sorting, pagination and full CRUD.

All routes are listed with examples in [Route reference (Task 6)](#route-reference-task-6).

### 5. Run the tests

Server-side suite:

```bash
bin/rails test
```

Current expected result: **`80 runs, 703 assertions, 0 failures, 0 errors, 0 skips`** (Task 7
captured output: [`docs/task7-test-run.txt`](docs/task7-test-run.txt); the earlier Task 6 capture is
preserved in [`docs/test-run.txt`](docs/test-run.txt)).

The server suite covers model validations (including requester-must-be-student, staff-only
assignee/author, missing and non-numeric foreign-key ids), email normalization and uniqueness,
database constraints/foreign-key delete policies/CHECK constraints, every RESTful route for both
resources (success, `422` field errors with retained input, `404`), status/priority/author filters,
sort and pagination edge cases, Turbo Frame and Turbo Stream markup, Turbo `_top` navigation
attributes, client-validation hooks, eager-loading query counts and the health check. Tests run
**serially** (`test/test_helper.rb`): SQLite uses one test database file and parallel threads contend
for its write lock. npm may print an informational warning about the `esbuild` postinstall script that
does not affect the build or tests.

Task 7 browser system tests (real Headless Chrome via Capybara + Selenium):

```bash
npm run build
bin/rails test:system
```

Current expected result: **`11 runs, 144 assertions, 0 failures, 0 errors, 0 skips`**; captured output:
[`docs/system-test-run.txt`](docs/system-test-run.txt). Chrome and a matching ChromeDriver are
required (Selenium Manager resolves them). Run `npm run build` first when JavaScript changed so the
system-test server serves the current `app/assets/builds/application.js`. The system tests cover the
main client flows end to end in Chromium: frame filters/priority/sort/pagination, loading state,
request CRUD with client validation and in-flight submit lock, server `422` field errors, repair notes
CRUD, streamed in-place deletes and focus, failed-frame retry, server-500 retry, missing-frame
full-page recovery, and normal-flow browser console log assertion (no `SEVERE`/`WARNING` entries).

Optional quality checks (used by the generated CI workflow; in Windows PowerShell prefix `bin/...` with `ruby`):

```bash
bin/rubocop
bin/brakeman --no-pager
```

## Configuration

All configuration is optional for local development; the application needs **no secrets** to start.
The template is [`.env.example`](.env.example). Copy it to `.env` (ignored by Git) if you want to override values:

```bash
cp .env.example .env
```

`dotenv-rails` loads `.env` in development and test. Supported variables:

| Variable | Suggested value | Purpose |
| --- | --- | --- |
| `PORT` | `3000` | Port used by Puma when you run `bin/rails server`. `bin/dev` exports `PORT` from the shell (falling back to 3000), so pass a custom value as `PORT=4000 bin/dev` rather than only changing `.env`. |
| `RAILS_MAX_THREADS` | `5` | Sets Puma threads and the Active Record connection pool size. If unset, Puma falls back to 3 and the pool to 5. |
| `DATABASE_URL` | commented example | Optional SQLite URL override for the development database. |

`.gitignore` excludes `.env*` except `.env.example`, `config/*.key`, local SQLite files, logs, `node_modules`
and built assets. `config/credentials.yml.enc` is encrypted and its key is not committed. Never commit
`.env`, `config/master.key` or any real credentials.

## Database notes

- Schema authority is `db/schema.rb`; migrations live in `db/migrate/`. The Task 6 migration
  `20261221175216_enforce_task6_integrity.rb` adds explicit `ON DELETE` foreign-key actions, CHECK
  constraints, a `users.role` index and filter/sort indexes. Full details and delete policy are in
  [`docs/data-model.md`](docs/data-model.md).
- To rebuild from scratch, remove both SQLite files and run setup again:

  ```bash
  rm -f storage/development.sqlite3 storage/test.sqlite3
  bin/rails db:setup
  ```

  In PowerShell: `Remove-Item storage\development.sqlite3,storage\test.sqlite3 -ErrorAction SilentlyContinue; ruby bin/rails db:setup`.
- Rails 8.1 + SQLite detail: `db:setup` loads the schema into both the development and the test database.
  If you delete only `storage/development.sqlite3` while a populated `storage/test.sqlite3` remains, SQLite
  can reject the schema reload with a foreign-key error. Delete both files as shown above, or rebuild only
  development with `SKIP_TEST_DATABASE=1 bin/rails db:setup` (PowerShell: `$env:SKIP_TEST_DATABASE='1'; ruby bin/rails db:setup`).
- If you delete or reset only the test database, rebuild its schema with `bin/rails db:test:prepare` before
  running `bin/rails test`; the test command does not run pending migrations by itself. CI runs
  `bin/rails db:test:prepare test`.
- Database constraints include `users.role IN (0, 1)`, `repair_requests.category IN (0..4)`,
  `priority IN (0..2)`, `status IN (0..3)`, unique email indexes (`email` and `lower(email)`), and the
  explicit foreign-key policies: requester `RESTRICT`, assignee `SET NULL`, note author `RESTRICT`, and
  notes `CASCADE` when their request is deleted. Role rules (requester student, assignee/author staff)
  are enforced by model validations; tests cover both layers.

## Smoke verification

With the server running:

```bash
curl -i http://127.0.0.1:3000/up
curl -s http://127.0.0.1:3000/repair_requests
curl -s "http://127.0.0.1:3000/repair_requests?status=open&sort=oldest&page=1"
curl -s "http://127.0.0.1:3000/repair_updates?author_id=3&sort=newest&page=1"
```

Expected:

- `/up` returns `200 OK` with a small HTML health page.
- `/repair_requests` returns `200 OK`, contains `<turbo-frame id="repair_requests_list">`, the filter form,
  five seeded request cards and pagination (`Showing 1–5 of 5`, `Page 1 of 1`).
- The seeded requests are `Desk lamp socket sparks`, `Shower drain is blocked`, `Bunk bed ladder is loose`,
  `Window latch is broken` and `Wi-Fi drops every evening (duplicate)` with totals
  `Total requests 5`, `Open 2`, `In progress 1`, `Resolved 1`, `Cancelled 1`.
- `/repair_updates` returns `200 OK`, contains `<turbo-frame id="repair_updates_list">` and the three seeded notes.
- Pages load `/assets/application-*.js` (Turbo + Stimulus) and `/assets/application-*.css`.

## Route reference (Task 6)

Track B responses are HTML (or Turbo Stream fragments for the streamed delete). There is no JSON API.
`status` values: `open`, `in_progress`, `resolved`, `cancelled`; `priority`: `low`, `normal`, `urgent`;
`category`: `plumbing`, `electrical`, `furniture`, `network`, `other`. `PUT` is accepted as an alias
of `PATCH` by Rails.

**Frames:** `repair_requests_list`, `repair_request_form`, `repair_updates_list`, `repair_update_form`.
List frames contain the filter form, results and pagination. New/edit forms live inside their form frame
and submit with `data-turbo-frame="_top"`; cross-page links inside a frame also use `_top`. The complete
conventions, Turbo Stream templates and error shape are in [`docs/route-contract.md`](docs/route-contract.md).

**Collection query parameters (both resources):** `page` (scalar, 1-based; invalid/non-scalar → 1 and
pages past the end clamp to the last page), `sort=newest|oldest` (default newest; invalid → newest),
fixed page size 5. Repair requests accept `status` and (added in Task 7) `priority` — both optional and
combinable; repair updates accept `author_id` (must be a staff id). Invalid filter values are ignored.
Pagination and delete links preserve filter and sort parameters. The Task 7 client uses
`data-turbo-action="advance"` so applying a filter, sorting, paging or clearing also updates the
browser URL query string while replacing only the list frame.

### RepairRequests — 7 RESTful routes

| Method & path | Example request | Expected success | Failure |
| --- | --- | --- | --- |
| `GET /repair_requests` (also `GET /`) | `GET /repair_requests?status=open&priority=urgent&sort=oldest&page=1` | `200`; `repair_requests_list` frame with Status/Priority/Order filter form, cards (up to 5 per page), pagination; totals in `#repair_requests_stats` | invalid query values fall back and still return `200` |
| `GET /repair_requests/new` | `GET /repair_requests/new` | `200`; `repair_request_form` frame with blank form; requester options only students, assignee options only staff | — |
| `POST /repair_requests` | `POST /repair_requests` with `repair_request[title]`, `[room]`, `[category]`, `[description]`, `[priority]`, `[status]`, `[requester_id]`, `[assignee_id]` | `302` to `/repair_requests/:id`, flash “Repair request was created.” | `422` re-rendered form with `.form-errors`, field errors, aria attributes and retained input |
| `GET /repair_requests/:id` | `GET /repair_requests/2` | `200`; detail page with status/priority chips, metadata, repair notes, Add/Edit/Delete note and request actions | `404` for a missing id |
| `GET /repair_requests/:id/edit` | `GET /repair_requests/2/edit` | `200`; `repair_request_form` frame with saved values and `_method=patch` | `404` for a missing id |
| `PATCH /repair_requests/:id` (`PUT` too) | `PATCH /repair_requests/2` with permitted `repair_request[...]` fields | `302` to `/repair_requests/:id`, flash “Repair request was updated.” | `422` form with errors and retained input, DB unchanged; `404` for missing id |
| `DELETE /repair_requests/:id` | HTML: `DELETE /repair_requests/2`; stream: `DELETE /repair_requests/2?stream=list&status=open&priority=urgent&sort=newest&page=1` with `Accept: text/vnd.turbo-stream.html` | HTML: `302` to `/repair_requests`, flash “Repair request was deleted.”, dependent notes removed. Stream (`stream=list`): `200 text/vnd.turbo-stream.html` updating `repair_requests_list`, replacing `repair_requests_stats` and `flash` | `404` for missing id; stream header without `stream=list` falls back to the HTML `302` |

Example `POST /repair_requests` parameters:

```text
repair_request[title]=Leaking kitchen tap
repair_request[room]=A2-105
repair_request[category]=plumbing
repair_request[description]=The shared kitchen tap drips continuously and wastes water.
repair_request[priority]=urgent
repair_request[status]=open
repair_request[requester_id]=1
repair_request[assignee_id]=3
```

Example `PATCH /repair_requests/2` parameters (omitted fields keep their stored value; a blank
`assignee_id` unassigns):

```text
repair_request[status]=resolved
repair_request[priority]=normal
repair_request[assignee_id]=3
repair_request[description]=The tap washer was replaced and the leak is fixed.
```

Validation: `title` required ≤120 chars, `room` required ≤50, `description` required ≤2000;
`category`/`priority`/`status` must be valid enum values; `requester_id` must be an existing student;
`assignee_id` is blank or an existing staff user. Unknown attributes are ignored by strong parameters.
Field error ids include `repair_request_title_error`, `repair_request_requester_error`,
`repair_request_assignee_error`, `repair_request_category_error`, `repair_request_description_error`.

### RepairUpdates — 7 RESTful routes

| Method & path | Example request | Expected success | Failure |
| --- | --- | --- | --- |
| `GET /repair_updates` | `GET /repair_updates?author_id=3&sort=oldest&page=1` | `200`; `repair_updates_list` frame with author/sort filter, note cards (up to 5 per page), pagination | invalid query values fall back and still return `200` |
| `GET /repair_updates/new` | `GET /repair_updates/new?repair_request_id=2` | `200`; `repair_update_form` frame; valid `repair_request_id` is preselected, author options only staff | invalid `repair_request_id` is ignored (`200` form with no selection) |
| `POST /repair_updates` | `POST /repair_updates` with `repair_update[repair_request_id]`, `[author_id]`, `[body]` | `302` to `/repair_requests/:repair_request_id#repair_updates`, flash “Repair note was added.” | `422` form with visible errors/retained input; unknown/non-numeric request or author id and student author are `422` |
| `GET /repair_updates/:id` | `GET /repair_updates/1` | `200`; note body, author, parent request link, Edit/Delete controls | `404` for missing id |
| `GET /repair_updates/:id/edit` | `GET /repair_updates/1/edit` | `200`; `repair_update_form` frame with saved values, request/author selected, `_method=patch` | `404` for missing id |
| `PATCH /repair_updates/:id` (`PUT` too) | `PATCH /repair_updates/1` with `repair_update[repair_request_id]`, `[author_id]`, `[body]` | `302` to `/repair_requests/:repair_request_id#repair_updates`, flash “Repair note was updated.” | `422` form with errors/retained input, stored note unchanged; `404` for missing id |
| `DELETE /repair_updates/:id` | HTML: `DELETE /repair_updates/1`; stream: `DELETE /repair_updates/1?stream=list&author_id=3&sort=newest&page=1` with `Accept: text/vnd.turbo-stream.html` | HTML: `302` to `/repair_requests/:repair_request_id#repair_updates`, flash “Repair note was deleted.”, request remains. Stream (`stream=list`): `200 text/vnd.turbo-stream.html` updating `repair_updates_list` and replacing `flash` | `404` for missing id; stream header without `stream=list` falls back to the HTML `302` |

Example `POST /repair_updates` parameters:

```text
repair_update[repair_request_id]=2
repair_update[author_id]=3
repair_update[body]=Plumber visited this morning and unblocked the main drain.
```

Example `PATCH /repair_updates/1` parameters:

```text
repair_update[repair_request_id]=2
repair_update[author_id]=3
repair_update[body]=Plumber visited this morning; the drain is clear and water is flowing normally.
```

Validation: `repair_request_id` must be an existing repair request; `author_id` must be an existing
staff user; `body` is required (≤2000 chars). Unknown attributes are ignored. Field error ids are
`repair_update_repair_request_error`, `repair_update_author_error` and `repair_update_body_error`.

### Errors and access control

- There is no authentication in Task 6; all routes are public and seed accounts supply student/staff
  identities. Accordingly `401`/`403` unauthorized responses are not applicable yet. Domain validation
  still rejects staff requesters, student assignees/authors and dangling ids with `422` field errors.
- Every `422` response uses the same error representation on Track B: `.form-errors` summary,
  field-level `.field-error` next to each offending input, `aria-invalid="true"` and
  `aria-describedby`, with the entered values preserved. Unknown routes and missing record ids return `404`.
- For `Accept: text/vnd.turbo-stream.html`, `DELETE` with `stream=list` returns the Turbo Stream
  template; all other successful creates/updates/deletes redirect with `302`.

## Project structure

```text
app/
  controllers/
    repair_requests_controller.rb             # full CRUD, status + priority filter, sort, pagination
    repair_updates_controller.rb              # full CRUD, author filter, sort, pagination
  models/
    user.rb                                   # students and staff; normalized unique email
    repair_request.rb                         # enums, validations, requester/assignee/notes associations
    repair_update.rb                          # staff-authored progress note validations
    paginator.rb                              # offset paginator with safe page handling
  helpers/application_helper.rb               # field errors/aria, nav state, note cancel fallback
  views/
    repair_requests/                          # index, show, new, edit, _form, _list, _stats, destroy.turbo_stream
    repair_updates/                           # index, show, new, edit, _form, _list, destroy.turbo_stream
    shared/                                   # header, footer, flash, app_error panel, form_errors, pagination
    layouts/application.html.erb              # module script, stylesheet, shell
  assets/stylesheets/application.css          # responsive design, loading/error states, focus-visible styles
  javascript/
    application.js                            # Turbo + Stimulus entry point
    controllers/app_feedback_controller.js    # submit lock, error panel + retry, focus restoration, loading
    controllers/form_validation_controller.js # progressive client-side field validation
config/
  routes.rb                                   # /, /repair_requests CRUD, /repair_updates CRUD, /up
  boot.rb                                     # Windows non-ASCII path fallback for bootsnap
db/
  migrate/                                    # Task 5 tables, Task 6 integrity migration, Task 7 priority index
  schema.rb                                   # generated schema (defaults, indexes, FKs, checks)
  seeds.rb                                    # idempotent demo data
docs/
  project-brief.md / .pdf                     # Task 5 one-page brief
  data-model.md                               # Task 6 per-table description, delete policy, indexes
  er-diagram.svg / .png                       # Task 6 ER diagram (vector + raster)
  route-contract.md                           # Task 6 full Track B route contract & verification map
  test-run.txt                                # Task 6 captured server run (78 runs, historical)
  task7-walkthrough.md                        # Task 7 screens, screenshots and manual user-story walkthrough
  task7-submission.md                         # concise Task 7 screens + screenshots + run instructions
  task7-test-run.txt                          # captured Task 7 server test output (80 runs)
  system-test-run.txt                         # captured Headless Chrome system test output (11 runs)
  task8-submission.md                         # Task 8 final submission status, checklist and evidence
  task8-video-script.md                       # Task 8 English voiceover script and shot list
  screenshots/                                # Task 7 screenshots (desktop, mobile, loading/error states)
test/
  application_system_test_case.rb             # Headless Chrome + Capybara/Selenium harness
  models/                                     # validations, associations, DB integrity/constraints
  integration/                                # RepairRequests/RepairUpdates routes, frames/streams, health
  system/                                     # real-browser main flows, validation, error/retry, console checks
Procfile.dev                                  # web + js processes for bin/dev
.env.example                                  # documented optional configuration
Gemfile / Gemfile.lock                        # locked Ruby dependencies
package.json / package-lock.json              # locked JavaScript dependencies
```

## Domain model

| Entity | Key fields | Relationships |
| --- | --- | --- |
| `User` | `name`, `email` (unique), `role` (`student` / `staff`) | Has many submitted `repair_requests` (as requester); may be assignee on many requests; authors many `repair_updates`. `users` is seeded and not a CRUD resource. |
| `RepairRequest` | `requester_id`, optional `assignee_id`, `title`, `room`, `category`, `description`, `priority`, `status` | Belongs to a student as `requester`, optionally to a staff `assignee`; has many `repair_updates` (destroyed with the request). |
| `RepairUpdate` | `repair_request_id`, `author_id`, `body` | Belongs to a `RepairRequest`; belongs to a staff `User` as `author`. |

- Categories: `plumbing`, `electrical`, `furniture`, `network`, `other` (default). Priority: `low`,
  `normal` (default), `urgent`. Status: `open` (default), `in_progress`, `resolved`, `cancelled`.
- Workflow: a student files a request → staff edit/assign it and move its status through the repair
  workflow → staff add progress notes → the request is marked resolved or cancelled. Status is an
  explicit field on the request, not derived from notes; deleting a request removes its notes.
- Delete policy: deleting a user is refused if they are a requester or wrote notes; removing a staff
  assignee nullifies `assignee_id` on their requests; deleting a request cascades to its notes.
  Database foreign keys carry explicit `RESTRICT` / `SET NULL` / `CASCADE` actions and model
  associations declare matching `dependent:` policies.
- Seeded demo data: 2 students, 2 staff members, 5 requests across all four statuses and 3 repair notes.
  The full schema, CHECK constraints, indexes and normalization notes are in [`docs/data-model.md`](docs/data-model.md).

## Task 5, Task 6 and Task 7 scope

**Task 5 deliverables included:** chosen topic, target users, user stories and entity relationships in
the [one-page brief](docs/project-brief.md); locked **Rails + Turbo** approach; one Git repository;
clean `db:setup` and idempotent seeds (`db:seed`); `/up` returning 200; read-only history preserved in the git history; locked Ruby
and npm dependencies; `.env.example`; README with prerequisites/setup/run/test.

**Task 6 deliverables included:**

- explicit foreign-key delete actions, CHECK constraints, unique/filter/sort indexes and up-to-date
  `db/schema.rb`; per-table documentation and ER diagram (`docs/data-model.md`, `docs/er-diagram.svg`/`.png`);
- full CRUD for both public resources under Track B: **RepairRequests** (7 REST routes) and
  **RepairUpdates** (7 REST routes), including show pages and request-detail note management;
- pagination on both collection routes, `status` filter on requests, `author_id` filter on notes,
  `newest`/`oldest` sort and preserved query parameters across pagination;
- Turbo Frames (`repair_requests_list`, `repair_request_form`, `repair_updates_list`,
  `repair_update_form`) and Turbo Stream delete templates (`destroy.turbo_stream.erb` for both resources);
- strong parameters and model validations; invalid input returns `422` with field-level errors and
  retained values; `404` for missing records; consistent flash notices;
- eager loading on index actions (no N+1); request/model tests covering every route; route reference in
  README and [docs/route-contract.md](docs/route-contract.md); captured full test run in
  [docs/test-run.txt](docs/test-run.txt).

**Task 7 deliverables included:**

- client-side form validation with inline messages, `aria-invalid`/`aria-describedby` and first-error
  focus; server `422` field errors remain visible next to the offending controls with entered values;
- disabled submit buttons with `Saving…` / `Applying…` while requests are in flight; success flash
  confirmations; confirmation dialogs for deleting requests and notes;
- explicit loading states on list frames, empty states throughout, and a unified readable error panel
  with a working **Retry** for network failures, server `5xx` responses and missing frames;
- frame-scoped filter/sort/pagination updates with URL query sync (`data-turbo-action="advance"`),
  optional `priority` filter on requests, in-place Turbo Stream deletes with preserved frames/filters
  and focus moved to the confirmation message;
- responsive/semantic/accessible styling (including 390 px mobile layout and reduced-motion spinner);
- 11 real Headless-Chrome system tests plus expanded server tests; screenshots and a manual
  user-story walkthrough in [docs/task7-walkthrough.md](docs/task7-walkthrough.md), with a
  Teams-ready summary in [docs/task7-submission.md](docs/task7-submission.md). The Task 7 submission
  package is: repository link, implemented screens with screenshots and run instructions.

**Deliberately outside Tasks 6–7:** authentication/sign-in, per-user authorization and ownership
scoping, file or photo uploads, email/notifications, automatic note-to-status transitions, full-text
search and per-page overrides. The Task 6 Teams package remains: repository link, ER diagram, route
reference and full test-run output.

## Windows notes

- PowerShell does not execute the extensionless `bin/rails` script directly. Use `ruby bin/rails <command>` or
  `bundle exec rails <command>` there; Git Bash and WSL accept `bin/rails <command>`.
- `bin/dev` is a POSIX `sh` script that uses Foreman. Run it from Git Bash/WSL, or start the Rails server and
  `npm run build -- --watch=forever` in two separate terminals. On Windows, always stop `bin/dev` normally
  (Ctrl-C); if it is force-killed externally, check for any lingering `node`/esbuild watcher process.
- `config/boot.rb` only loads Bootsnap when the path is ASCII on Windows. Bootsnap's native cache loader failed with
  `Errno::E-01` for checkouts under a non-ASCII folder such as `E:\工作区`; the guard keeps that checkout working
  and leaves Bootsnap enabled on normal paths. No application behavior depends on this cache.
- npm 11 may print an `install-scripts` warning for `esbuild@0.28.2`; the binary build still succeeds. If a future
  npm version blocks postinstall scripts, approve or allow `esbuild`'s install script in that environment.
- Tests run serially by design because the project uses one SQLite test database file.
