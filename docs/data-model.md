# DormFix Data Model (Task 6)

The database schema is defined by the migrations in [`db/migrate`](../db/migrate) and dumped in
[`db/schema.rb`](../db/schema.rb) (schema version `20261221185125`). This document describes the
three tables, their keys and constraints, the delete policy of every foreign key, and how the indexes
serve the Task 6 route contract.

![DormFix ER diagram](er-diagram.png)

Vector source: [`er-diagram.svg`](er-diagram.svg).

## Design rules

- Every table has an integer primary key `id`, `created_at`/`updated_at` timestamps, explicit column
  types and `NOT NULL` on every column that is required.
- All four foreign keys are declared in the schema with an explicit `ON DELETE` action. The SQLite
  foreign-key enforcement is on (`PRAGMA foreign_keys = 1`); the model associations declare matching
  `dependent:` policies for deletes made through Active Record.
- Uniqueness is enforced by database unique indexes, not only by model validations:
  `users.email` has a plain unique index and a second unique expression index on `lower(email)`.
- Columns used by filters, sorts and foreign-key lookups are indexed; see
  [Index coverage for the route contract](#index-coverage-for-the-route-contract).
- Database `CHECK` constraints mirror every integer enum, so raw SQL cannot store an out-of-range role,
  category, priority or status.
- Data is normalized and there are no duplicated aggregate columns; see
  [Normalization and derived values](#normalization-and-derived-values).

## `users`

**Purpose:** the people in the repair workflow. A `student` reports faults and follows requests; a
`staff` member can be assigned requests and can author repair notes. Accounts are seeded in Task 6 —
authentication is not part of this task's route contract.

| Column | Type | Null | Default / constraint |
| --- | --- | --- | --- |
| `id` | integer | no | primary key |
| `name` | string | no | |
| `email` | string | no | stored trimmed and lower-cased by the model; unique index on `email` and unique expression index on `lower(email)` |
| `role` | integer | no | default `0` (`student`); CHECK `role IN (0, 1)` — `0 = student`, `1 = staff` |
| `created_at` | datetime | no | |
| `updated_at` | datetime | no | |

**Indexes:** `index_users_on_email` (unique), `index_users_on_lower_email` (unique expression on
`lower(email)`), `index_users_on_role` (used when forms load students or staff).

**Relationships:** a user submits many `repair_requests` as `requester`; a staff user may be the
`assignee` of many repair requests; a staff user authors many `repair_updates`. The model validates
that an assignee and a note author are staff members.

## `repair_requests`

**Purpose:** one reported dormitory fault and its position in the repair workflow. It records who
reported it, who (if anyone) is responsible, where the fault is, how urgent it is and its current
status.

| Column | Type | Null | Default / constraint |
| --- | --- | --- | --- |
| `id` | integer | no | primary key |
| `requester_id` | integer | no | FK → `users.id`, `ON DELETE RESTRICT` |
| `assignee_id` | integer | yes | FK → `users.id`, `ON DELETE SET NULL`; must reference a staff user when present (model validation) |
| `title` | string | no | |
| `room` | string | no | |
| `category` | integer | no | default `4` (`other`); CHECK `category IN (0, 1, 2, 3, 4)` |
| `description` | text | no | |
| `priority` | integer | no | default `1` (`normal`); CHECK `priority IN (0, 1, 2)` |
| `status` | integer | no | default `0` (`open`); CHECK `status IN (0, 1, 2, 3)` |
| `created_at` | datetime | no | |
| `updated_at` | datetime | no | |

Enum mappings: category `0 = plumbing, 1 = electrical, 2 = furniture, 3 = network, 4 = other`;
priority `0 = low, 1 = normal, 2 = urgent`; status `0 = open, 1 = in_progress, 2 = resolved,
3 = cancelled`.

**Indexes:**

- `index_repair_requests_on_requester_id` — FK lookup by requester.
- `index_repair_requests_on_assignee_id` — FK lookup by assignee.
- `index_repair_requests_on_status_and_priority` — carried over from Task 5 for status + priority lookups.
- `index_repair_requests_status_created_id` on `(status, created_at, id)` — filtered list ordered by
  creation time (`GET /repair_requests?status=…&sort=…`).
- `index_repair_requests_priority_created_id` on `(priority, created_at, id)` — Task 7's optional
  priority filter ordered by creation time (`GET /repair_requests?priority=…&sort=…`).
- `index_repair_requests_created_id` on `(created_at, id)` — unfiltered list ordered by creation time.
- `index_repair_requests_on_created_at` — carried over from Task 5; the `(created_at, id)` index also
  covers this prefix.

**Relationships:** belongs to a `User` as `requester`; belongs optionally to a staff `User` as
`assignee`; has many `repair_updates`, which are deleted with the request.

## `repair_updates`

**Purpose:** a progress note written by a staff member on a repair request (for example a scheduled
visit or a completed repair). Notes are ordered chronologically on the request detail page.

| Column | Type | Null | Default / constraint |
| --- | --- | --- | --- |
| `id` | integer | no | primary key |
| `repair_request_id` | integer | no | FK → `repair_requests.id`, `ON DELETE CASCADE` |
| `author_id` | integer | no | FK → `users.id`, `ON DELETE RESTRICT`; must reference a staff user (model validation) |
| `body` | text | no | |
| `created_at` | datetime | no | |
| `updated_at` | datetime | no | |

**Indexes:**

- `index_repair_updates_on_repair_request_id` — FK lookup.
- `index_repair_updates_on_repair_request_id_and_created_at` — notes of one request in chronological order.
- `index_repair_updates_on_author_id` — FK lookup by author.
- `index_repair_updates_author_created_id` on `(author_id, created_at, id)` — filtered list ordered by
  creation time (`GET /repair_updates?author_id=…&sort=…`).
- `index_repair_updates_created_id` on `(created_at, id)` — unfiltered list ordered by creation time.

**Relationships:** belongs to a `RepairRequest`; belongs to a `User` as `author`.

## Relationships and delete behaviour

| Child column | References | `ON DELETE` | Why | Matching Active Record policy |
| --- | --- | --- | --- | --- |
| `repair_requests.requester_id` | `users.id` | `RESTRICT` | A reported fault must keep its reporter; deleting a user with submitted requests is refused. | `User has_many :repair_requests, dependent: :restrict_with_exception` |
| `repair_requests.assignee_id` | `users.id` | `SET NULL` (`nullify`) | If a staff member is removed, their requests return to the unassigned queue instead of disappearing. | `User has_many :assigned_requests, dependent: :nullify` |
| `repair_updates.repair_request_id` | `repair_requests.id` | `CASCADE` | A note has no meaning without its request, so it is removed together with the request. | `RepairRequest has_many :repair_updates, dependent: :destroy` |
| `repair_updates.author_id` | `users.id` | `RESTRICT` | An authored note keeps its author; deleting a user who wrote notes is refused. | `User has_many :repair_updates, dependent: :restrict_with_exception` |

Cardinalities: `User 1 — N RepairRequest` (as requester); `User 0..1 — N RepairRequest` (as optional
assignee); `RepairRequest 1 — N RepairUpdate`; `User 1 — N RepairUpdate` (as author).

The foreign keys are created by the Task 5 migrations and receive their explicit delete actions in
[`20261221175216_enforce_task6_integrity.rb`](../db/migrate/20261221175216_enforce_task6_integrity.rb).
Because Rails rebuilds SQLite tables while changing foreign keys, that migration runs outside the
default DDL transaction with referential integrity temporarily disabled. `check_all_foreign_keys_valid!`
verifies every row before the block re-enables enforcement on exit. The same migration adds the
filter/sort indexes, the `users.role` index and the CHECK constraints.
Task 7 adds the optional priority filter index in
[`20261221185125_add_priority_filter_index.rb`](../db/migrate/20261221185125_add_priority_filter_index.rb);
it only adds an index and does not change any column or constraint.

## Normalization and derived values

- **Normal form:** the schema is in third normal form. User identity (`name`, `email`, `role`) is stored
  once in `users` and referenced by id; request attributes depend only on `repair_requests.id`; note
  text depends only on `repair_updates.id`. No non-key attribute depends on another non-key attribute
  or repeats as a group across rows. There are no transitive dependencies or repeating groups.
- **Closed value sets:** roles, categories, priorities and statuses have no extra descriptive columns,
  so they are stored as integer enum columns with CHECK constraints rather than lookup tables. If the
  vocabulary later needs editable metadata, those columns can be normalised into reference tables.
- **Normalised email:** `User#normalize_email` trims whitespace and lower-cases the address before
  validation. The unique index on `lower(email)` enforces the same rule for raw SQL inserts; the plain
  unique index on `email` is kept as well.
- **Derived values:** no counter caches, computed columns or duplicated aggregate values are stored.
  The queue's total and per-status counts and a request's number of notes are computed from the rows
  when they are displayed. A request's `status` is an explicit workflow decision made through the
  update contract, not an automatic aggregate of its notes.
- **Timestamps:** `created_at` and `updated_at` are maintained by Active Record and are non-null on
  every table. Primary key uniqueness and foreign-key integrity are enforced by the database.

## Index coverage for the route contract

| Route / query parameter | Backing column(s) | Index used / available |
| --- | --- | --- |
| `GET /repair_requests?status=open&sort=newest` | `status`, `created_at`, `id` | `index_repair_requests_status_created_id` |
| `GET /repair_requests?priority=urgent&sort=oldest` | `priority`, `created_at`, `id` | `index_repair_requests_priority_created_id` |
| `GET /repair_requests?sort=oldest` | `created_at`, `id` | `index_repair_requests_created_id` |
| `GET /repair_requests?page=2` | pagination over the same sort order | same sort indexes |
| `GET /repair_requests/:id` | primary key | SQLite rowid / `id` primary key |
| `GET /repair_updates?author_id=2&sort=newest` | `author_id`, `created_at`, `id` | `index_repair_updates_author_created_id` |
| `GET /repair_updates?sort=oldest` | `created_at`, `id` | `index_repair_updates_created_id` |
| Request detail notes | `repair_request_id`, `created_at` | `index_repair_updates_on_repair_request_id_and_created_at` |
| Form options: students / staff / assignees | `users.role` | `index_users_on_role` |
| Email uniqueness | `email`, `lower(email)` | `index_users_on_email`, `index_users_on_lower_email` |

Deleting a request removes its notes through the foreign key and through `dependent: :destroy`;
assigned-request and requester lookups use their foreign-key indexes. The list actions eager load
associations so that index rendering does not issue per-row queries.
