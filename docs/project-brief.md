# DormFix — Project Brief

- **Course task:** Task 5 — Topic Selection and Project Setup
- **Author:** Zhang Bo
- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **Chosen frontend approach:** Rails + Turbo (Hotwire) — kept for the rest of the course

## Topic

**DormFix — a dormitory repair request desk.** Broken sockets, blocked showers and loose furniture are
usually reported in group chats or on paper. Requests get lost or duplicated, and students cannot see
what happens next. DormFix gives each dormitory one shared queue to submit, triage, assign and track
repairs from report to resolution.

**Target users:** dormitory students, who report faults and follow progress; residence and maintenance
staff, who review, prioritise, assign and resolve requests.

## Core user stories

1. **As a** student, **I want to** submit a repair request with my room, a category, a description and a
   priority, **so that** dormitory maintenance can act on the fault without me chasing them in a chat group.
2. **As a** maintenance staff member, **I want to** filter requests by status and priority and assign
   urgent ones to a repairer, **so that** serious faults are handled first and nothing is forgotten.
3. **As a** student, **I want to** edit or cancel my own open requests and follow their repair notes,
   **so that** I can correct mistakes and know when the repair is finished.

## Main entities and relationships

| Entity | Key attributes | Relationships |
| --- | --- | --- |
| `User` | `name`, `email` (unique), `role` (`student` / `staff`) | Submits many `RepairRequest`s as **requester**; may be **assignee** on many requests; authors many `RepairUpdate`s. |
| `RepairRequest` | `requester_id`, optional `assignee_id`, `title`, `room`, `category`, `description`, `priority`, `status` | Belongs to a `User` as **requester** and optionally a staff `User` as **assignee**; has many `RepairUpdate`s (destroyed with the request). |
| `RepairUpdate` | `repair_request_id`, `author_id`, `body` | Belongs to a `RepairRequest`; belongs to a staff `User` as **author**. |

**Workflow and CRUD scope.** Students create, read, edit, cancel or delete their own open requests and
read their repair notes. Staff read and filter the queue, assign or reassign a request, move it through
`open → in_progress → resolved` (or cancel an open request), delete invalid requests and create, edit or
delete progress notes. Categories are `plumbing`, `electrical`, `furniture`, `network` and `other`;
priorities are `low`, `normal` and `urgent`. Accounts are seeded demo users for now; sign-in is outside
Task 5. The complete write UI belongs to later course tasks.

## Chosen stack and rationale

**Rails + Turbo (Hotwire)**, one option chosen now and kept for the whole course. A single Rails 8.1
full-stack application: server-rendered views, **Turbo Frames** for in-page CRUD and filters, **Turbo
Streams** for live queue/status updates, **Stimulus** for small interactions, esbuild via npm, SQLite
and Minitest. There is no separate SPA, `backend/`/`frontend/` split or CORS layer.

This fits DormFix because a repair desk is a form- and list-heavy CRUD workflow. Hotwire keeps the
feedback of a single-page app without building a second client, so one team can deliver fast status
updates with less plumbing. A single repository and process is also simpler to run, test and reproduce
from a clean clone, leaving effort for domain rules such as staff-only assignment and audit notes.

## Task 5 implementation snapshot

`bundle exec rails db:setup` (or `bin/rails db:setup`) builds the schema and idempotently seeds **4 users,
5 repair requests and 3 repair notes**. `GET /up` returns **200**; `GET /` and `GET /repair_requests`
render the read-only queue from that data. Dependencies are locked (`Gemfile.lock`, `package-lock.json`),
configuration is documented in `.env.example`, and `README.md` covers prerequisites, setup, run and
tests. The verified suite contains **23 tests, 88 assertions, 0 failures**; RuboCop and Brakeman report
no offenses or warnings.
