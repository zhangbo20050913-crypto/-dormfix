# DormFix — Dormitory Repair Request Desk

DormFix is a small full-stack Rails application for reporting and tracking dormitory repairs.
Broken sockets, blocked showers and loose furniture are normally reported in group chats or on paper,
where requests get lost and students cannot see what is happening. DormFix keeps every request in one
shared queue so students can follow their reports and residence staff can triage, assign and resolve them.

This repository is the **Task 5 — Topic Selection and Project Setup** deliverable for Zhang Bo.
It contains the chosen topic, a locked frontend approach, a working Rails application, seeded data,
a read-only preview of the repair queue and automated tests. The full write workflow is intentionally
left for later course tasks.

- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **One-page project brief:** [`docs/project-brief.md`](docs/project-brief.md) ([printable PDF](docs/project-brief.pdf))
- **Author:** Zhang Bo

## Stack

**Chosen frontend approach (kept for the rest of the course): Rails + Turbo.**

- Ruby on Rails 8.1 in the default full-stack (non-API) mode, with **Hotwire** — Turbo Drive/Frames/Streams and Stimulus.
- One Rails application: there is no separate `backend/` or `frontend/` SPA.
- JavaScript is bundled by `jsbundling-rails` with **esbuild** from npm; pages include the compiled module through Propshaft.
- SQLite for development and test; Minitest for tests.
- Why Turbo: DormFix is a form- and list-heavy CRUD desk. Server-rendered pages with Turbo updates fit it better than a separate SPA: one app, one server process to run, no CORS or duplicated client state, and the fastest path to a reproducible clean-clone setup.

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

`db:setup` creates the SQLite database, loads `db/schema.rb` and runs `db/seeds.rb`.
Expected seed summary:

```text
Seeded 4 users, 5 repair requests and 3 repair updates.
```

The seeds are idempotent: running `bin/rails db:seed` again does not duplicate users,
requests or repair notes. Seed accounts are demo identities only; there is no sign-in yet.

### 4. Run the application

The easiest way is the development process runner:

```bash
bin/dev
```

`bin/dev` uses Foreman and `Procfile.dev` to start two processes: the Rails server (`web`) and
the esbuild watcher (`js`). It listens on `http://127.0.0.1:3000` by default.

You can also run the two processes yourself, which is handy on Windows:

```bash
npm run build -- --watch=forever
bin/rails server       # PowerShell: ruby bin/rails server; add -p 3000 -b 127.0.0.1 if needed
```

`--watch=forever` keeps esbuild watching even when no interactive terminal is attached to standard input;
plain `--watch` stops when stdin closes. For a one-off production-style build, run `npm run build` without the watch flag.

Then open:

- <http://127.0.0.1:3000/up> — Rails health check, expected HTTP 200.
- <http://127.0.0.1:3000/> or <http://127.0.0.1:3000/repair_requests> — read-only DormFix queue preview with the seeded requests.

### 5. Run the tests

```bash
bin/rails test
```

Current expected result: `23 runs, 88 assertions, 0 failures, 0 errors, 0 skips`.
The suite covers name and email validations, email normalization and format, case-insensitive email
uniqueness at both the model and database levels, the staff-only assignee/author rules, model and database
defaults, associations and cascading deletes, the health check and the rendered read-only page.
The jsbundling test hook rebuilds the JavaScript bundle automatically; npm may print an informational
warning about the `esbuild` postinstall script that does not affect the build or tests.

Optional quality checks (used by the generated CI workflow):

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

- Schema authority is `db/schema.rb`; migrations live in `db/migrate/`.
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
- `db:setup` loads the schema into both development and test databases. If you delete or reset only the test
  database, rebuild its schema with `bin/rails db:test:prepare` before running `bin/rails test`; the test
  command does not run pending migrations by itself. CI runs `bin/rails db:test:prepare test`.
- Not every constraint lives in SQLite: “assignee/author must be staff” is enforced by model validations.
  Name/email presence, email format, and the staff-only assignee/author rules are covered by the model tests.

## Smoke verification

With the server running:

```bash
curl -i http://127.0.0.1:3000/up
curl -s http://127.0.0.1:3000/repair_requests
```

Expected:

- `/up` returns `200 OK` with a small HTML health page.
- `/repair_requests` returns `200 OK` and contains five seeded titles such as
  `Desk lamp socket sparks`, `Shower drain is blocked`, `Bunk bed ladder is loose`,
  `Window latch is broken` and `Wi-Fi drops every evening (duplicate)`.
- The summary reads `Total requests 5`, with statuses `Open 2`, `In progress 1`, `Resolved 1`, `Cancelled 1`.
- The page loads `/assets/application-*.js` (Turbo + Stimulus) and `/assets/application-*.css`.

## Project structure

```text
app/
  controllers/repair_requests_controller.rb   # read-only index (Task 5 smoke slice)
  models/user.rb                              # students and staff; normalized unique email
  models/repair_request.rb                    # request, enums, validations, associations
  models/repair_update.rb                     # staff-authored progress note
  views/repair_requests/index.html.erb        # DormFix queue preview
  views/layouts/application.html.erb          # module script, stylesheet, metadata
  assets/stylesheets/application.css          # responsive design
  javascript/application.js                   # Turbo + Stimulus entry point
config/
  routes.rb                                   # /, /repair_requests (index only), /up
  boot.rb                                     # Windows non-ASCII path fallback for bootsnap
db/
  migrate/                                    # users, repair_requests, repair_updates
  schema.rb                                   # generated schema (defaults, indexes, FKs)
  seeds.rb                                    # idempotent demo data
docs/project-brief.md / .pdf                  # one-page Task 5 brief (source + printable copy)
test/
  models/                                     # validation, association, DB-constraint tests
  integration/                                # page, health and asset-tag tests
Procfile.dev                                  # web + js processes for bin/dev
.env.example                                  # documented optional configuration
Gemfile / Gemfile.lock                        # locked Ruby dependencies
package.json / package-lock.json              # locked JavaScript dependencies
```

## Domain model

| Entity | Key fields | Relationships |
| --- | --- | --- |
| `User` | `name`, `email`, `role` (`student` / `staff`) | Has many submitted `repair_requests` (as requester); has many assigned requests (as assignee); has many `repair_updates` (as author). |
| `RepairRequest` | `requester_id`, optional `assignee_id`, `title`, `room`, `category`, `description`, `priority`, `status` | Belongs to requester and optionally assignee (`User`); has many `repair_updates` (destroyed with the request). |
| `RepairUpdate` | `repair_request_id`, `author_id`, `body` | Belongs to a `RepairRequest`; belongs to a staff `User` as author. |

- Request categories: `plumbing`, `electrical`, `furniture`, `network`, `other`.
- Priority: `low`, `normal` (default), `urgent`.
- Status: `open` (default), `in_progress`, `resolved`, `cancelled`.
- Planned lifecycle: student submits a request → staff triages/assigns it → progress notes are added while the status moves through `in_progress` to `resolved`; an open request may be `cancelled`. Those write actions (complete CRUD) belong to later tasks.
- Seeded demo data: 2 students, 2 staff members, 5 requests across all four statuses and 3 repair notes.

## Task 5 scope

Included in this submission:

- Chosen topic, target users, user stories, entities and relationships (in the one-page brief).
- One locked frontend approach: **Rails + Turbo**, with Turbo/Stimulus built through npm/esbuild and loaded on the page.
- One Git repository, database created and seeded with `db:setup`, `/up` returning 200, and a working read-only list backed by the database.
- Locked Ruby and npm dependencies, `.env.example`, documentation and tests.

Deliberately not implemented yet:

- Full create/edit/delete screens for requests and repair notes, status-change forms, assignment UI, filters and pagination.
- Authentication, authorization, per-user scoping and file uploads.
- A Teams submission is a manual deliverable outside the repository: the repository link and the one-page brief.

## Windows notes

- PowerShell does not execute the extensionless `bin/rails` script directly. Use `ruby bin/rails <command>` or
  `bundle exec rails <command>` there; Git Bash and WSL accept `bin/rails <command>`.
- `bin/dev` is a POSIX `sh` script that uses Foreman. Run it from Git Bash/WSL, or start the Rails server and
  `npm run build -- --watch=forever` in two separate terminals.
- `config/boot.rb` only loads Bootsnap when the path is ASCII on Windows. Bootsnap's native cache loader failed with
  `Errno::E-01` for checkouts under a non-ASCII folder such as `E:\工作区`; the guard keeps that checkout working
  and leaves Bootsnap enabled on normal paths. No application behavior depends on this cache.
- npm 11 may print an `install-scripts` warning for `esbuild@0.28.2`; the binary build still succeeds. If a future
  npm version blocks postinstall scripts, approve or allow `esbuild`'s install script in that environment.
