# DormFix Route Contract — Task 6 (Track B: Rails + Turbo)

DormFix is a server-rendered Rails 8.1 application using **Track B — Rails + Turbo**. Every route
returns HTML or a Turbo Stream fragment; there is no JSON API. This document is the complete Task 6
contract: conventions, frame ids, Turbo Stream templates, error shape, and one row per route.
The Task 7 client keeps this server contract and adds the optional `priority` list filter, URL-synced
frame queries and progressive enhancement (see [task7-walkthrough.md](task7-walkthrough.md)).
The same route reference with examples is also in the [README](../README.md#route-reference-task-6).

Related documents: [Data model](data-model.md) · [ER diagram](er-diagram.svg) ·
[Full test run output](test-run.txt).

## Conventions

- **Resources:** `repair_requests` and `repair_updates` are the two public resources. Both use plural
  paths, standard RESTful Rails routes and `snake_case` parameter names. `users` is a seeded actor/reference
  table in Task 6; it is not exposed as a CRUD resource.
- **No authentication yet:** every Task 6 route is public. Unauthorised-access responses (`401`/`403`)
  are therefore not applicable in this task; they become relevant when sign-in and per-user permissions
  are added. Seed accounts stand in for students and staff.
- **Standard success responses:** create and update redirect with `302 Found` (and a flash notice).
  Delete redirects `302` when HTML is the negotiated response, or renders a Turbo Stream when
  `stream=list` is present and Turbo Stream is the negotiated/preferred response format as described below.
- **Validation failures:** invalid create/update requests return `422 Unprocessable Entity` and re-render
  the same new/edit form (same frame id) as HTML. The response contains a `.form-errors` summary with
  `role="alert"`, a field-level `.field-error` element beside each invalid input, `aria-invalid="true"`
  and `aria-describedby` on those inputs, and the entered values. Nothing is saved or changed.
- **Missing records:** `GET /:id`, `GET /:id/edit`, `PATCH /:id`, `PUT /:id` and `DELETE /:id` return
  `404 Not Found` when the id does not exist. Missing `repair_requests/new` or `repair_updates/new` is
  not an error; those are collection form routes.
- **Strong parameters:** only the fields listed under each resource below are permitted. Unknown fields
  (including client-supplied `id`, timestamps or injected attributes) are ignored by strong parameters.
- **Eager loading:** `RepairRequestsController#index` uses
  `includes(:requester, :assignee, :repair_updates)`; `RepairUpdatesController#index` uses
  `includes(:repair_request, :author)`. Index rendering therefore does not issue per-row association
  queries (covered by request tests).
- **Tests:** Minitest integration tests live in `test/integration/`. Tests run serially because SQLite
  has one test database file and parallel threads would contend for its write lock.
  The current full run is [docs/test-run.txt](test-run.txt).

### Frames and navigation

| Resource | List frame | Form frame |
| --- | --- | --- |
| `repair_requests` | `repair_requests_list` on `GET /repair_requests` (and inside `GET /`) | `repair_request_form` on `GET /repair_requests/new`, `GET /repair_requests/:id/edit`, and both `422` re-renders |
| `repair_updates` | `repair_updates_list` on `GET /repair_updates` | `repair_update_form` on `GET /repair_updates/new`, `GET /repair_updates/:id/edit`, and both `422` re-renders |

- Each list frame contains its filter/sort GET form, results and pagination. The form declares
  `data-turbo-frame="<resource>_list"`, so applying filters, clearing them or following a pagination link
  updates only the list frame. Page links keep the current filter, sort and page values as query
  parameters. A full-page request renders the same frame id for normal navigation.
- New/edit forms are wrapped in `<turbo-frame id="repair_request_form">` or
  `<turbo-frame id="repair_update_form">`. The forms themselves submit with
  `data-turbo-frame="_top"`, so a successful `302` is followed as a full-page navigation to the show or
  parent request page, and a `422` replaces the form page with its visible errors. The frame id still
  identifies the form for clients that want to address it directly.
- Cross-page links inside a list frame (request title, `View`, `Edit`, the empty-state create link; note
  request title, `View note`, `Edit`, the empty-state add link) carry `data-turbo-frame="_top"` so they
  navigate the whole page instead of looking for a missing frame. `Cancel` links inside the form frames
  also carry `data-turbo-frame="_top"`.
- Links outside frames (header navigation, show-page actions, request detail page) navigate normally.
- Create and update forms target `_top`. Delete buttons inside the collection list frames intentionally
  omit `_top`: they send `stream=list` so Turbo receives the in-place stream response described below.
  Delete buttons on detail pages do not send `stream=list`, so those form submissions fall back to the
  `302` redirect.

### Pagination, filters and sorting

| Resource | Query parameter | Accepted values | Default / invalid value |
| --- | --- | --- | --- |
| both lists | `page` | positive scalar page number | `1` for missing, non-numeric, non-scalar (array/object), zero or negative; a page beyond the last page clamps to the last page |
| both lists | per page | fixed `5` records per page | no `per_page` override is accepted |
| `repair_requests` | `status` | `open`, `in_progress`, `resolved`, `cancelled` | missing or unknown value means all statuses |
| `repair_requests` | `priority` | `low`, `normal`, `urgent` | missing, non-scalar or unknown value means all priorities; combines with `status` |
| `repair_updates` | `author_id` | id of a seeded staff user | missing, non-scalar, unknown, student id or non-numeric value means all staff authors |
| both lists | `sort` | `newest` (created_at DESC, id DESC) or `oldest` (created_at ASC, id ASC) | `newest`; any other value falls back to `newest` |

Pagination is rendered as a `<nav>` with `aria-label="Repair request pages"` or
`"Repair note pages"`, a “Showing first–last of total” summary, `Previous`/`Next` links with `rel="prev"` /
`rel="next"`, and a current-page indicator. When there is no next/previous page the control is a disabled
`span`, not a link. Out-of-range pages are clamped server-side and return `200`. Empty results render an
in-page `.empty-state` with a link to clear the filter or create the first record.

### Turbo Stream templates (delete)

A delete returns a Turbo Stream only when **both** conditions hold:

1. Turbo Stream is the negotiated/preferred response format: the request's `Accept` header offers
   `text/vnd.turbo-stream.html` before HTML (Turbo Drive sends it first for non-GET form submissions,
   e.g. `Accept: text/vnd.turbo-stream.html, text/html, application/xhtml+xml`), and
2. the query/form parameter `stream=list` is present.

Because Rails `respond_to` uses content negotiation, an `Accept` header that lists `text/html` before
`text/vnd.turbo-stream.html` chooses HTML and returns the `302` redirect even when the Turbo Stream
media type is also listed later. A Turbo Stream `Accept` without `stream=list` also gets the `302`.
If either condition is not met, a delete responds with `302 Found`. The templates are fixed:

| Trigger | Template | Stream elements (in order) |
| --- | --- | --- |
| `DELETE /repair_requests/:id?stream=list` | `app/views/repair_requests/destroy.turbo_stream.erb` | `<turbo-stream action="update" target="repair_requests_list">` re-renders the list partial (filter form, cards, pagination after deletion); `<turbo-stream action="replace" target="repair_requests_stats">` re-renders the summary counters; `<turbo-stream action="replace" target="flash">` updates the flash notice |
| `DELETE /repair_updates/:id?stream=list` | `app/views/repair_updates/destroy.turbo_stream.erb` | `<turbo-stream action="update" target="repair_updates_list">` re-renders the notes list partial (filter form, cards, pagination after deletion); `<turbo-stream action="replace" target="flash">` updates the flash notice |

The delete forms in the collection lists carry hidden parameters `stream=list` plus the current
`status`/`priority` or `author_id`, `sort` and `page` values, so the refreshed list keeps the same view. `flash` is the
stable wrapper `<div id="flash" class="flash-stack" aria-live="polite">` present on every page. A delete
from a request's detail page does **not** send `stream=list`; it falls back to the `302` redirect.

There are no `create.turbo_stream` or `update.turbo_stream` templates: successful create/update requests
always redirect (`302`). List and form updates use Turbo Frames as described above; deletions use Turbo
Streams for the in-place case.

## RepairRequests routes

Seven RESTful routes (`resources :repair_requests`); `PUT` is accepted as an alias of `PATCH` by Rails.
`GET /` renders the same index page as `GET /repair_requests`.

| Method and path | Action | Example request | Success response | Failure responses |
| --- | --- | --- | --- | --- |
| `GET /repair_requests` (also `GET /`) | `repair_requests#index` | `GET /repair_requests?status=open&priority=urgent&sort=oldest&page=1` (all query params optional) | `200 OK`; page with `<turbo-frame id="repair_requests_list">` containing filter form with Status/Priority/Order, up to 5 cards per page (`Desk lamp socket sparks` with seed data), pagination summary (`Page 1 of 1` for this example); card links to show/edit | Invalid `status`/`priority`/`sort`/`page` fall back as described above (`200`); no 400/404 for unknown values |
| `GET /repair_requests/new` | `new` | `GET /repair_requests/new` | `200 OK`; new form inside `<turbo-frame id="repair_request_form">`; requester options are students, assignee options are staff | n/a |
| `POST /repair_requests` | `create` | `POST /repair_requests` with `repair_request[...]` form parameters (example below) | `201` is not used on Track B; `302 Found` to `/repair_requests/:id` with flash “Repair request was created.” | `422 Unprocessable Entity`; same `repair_request_form` frame re-rendered with `.form-errors`, field errors and retained input |
| `GET /repair_requests/:id` | `show` | `GET /repair_requests/2` | `200 OK`; request detail, status/priority chips, metadata, existing repair notes and Add note/Edit/Delete controls | `404 Not Found` for a missing id |
| `GET /repair_requests/:id/edit` | `edit` | `GET /repair_requests/2/edit` | `200 OK`; persisted values in `<turbo-frame id="repair_request_form">`; `_method=patch` form | `404 Not Found` for a missing id |
| `PATCH /repair_requests/:id` (`PUT` also accepted) | `update` | `PATCH /repair_requests/2` with `repair_request[...]` form parameters | `302 Found` to `/repair_requests/:id` with flash “Repair request was updated.” | `422` re-rendered form with errors and retained input, database unchanged; `404` for a missing id |
| `DELETE /repair_requests/:id` | `destroy` | `DELETE /repair_requests/2` (HTML) or `DELETE /repair_requests/2?stream=list&status=open&sort=oldest&page=1` with `Accept: text/vnd.turbo-stream.html` | HTML: `302 Found` to `/repair_requests` with flash “Repair request was deleted.” and dependent notes removed. Stream (`stream=list`): `200 OK`, `text/vnd.turbo-stream.html`, elements from `destroy.turbo_stream.erb` above | `404 Not Found` for a missing id. A Turbo Stream `Accept` without `stream=list` gets the HTML `302` redirect |

### RepairRequest parameters and validation

`repair_request` is the required parameter wrapper. Permitted keys:

| Parameter | Rules |
| --- | --- |
| `repair_request[title]` | required string, maximum 120 characters |
| `repair_request[room]` | required string, maximum 50 characters |
| `repair_request[category]` | enum when supplied: `plumbing`, `electrical`, `furniture`, `network`, `other`; omission uses the default `other` (raw integer 4) |
| `repair_request[description]` | required text, maximum 2000 characters |
| `repair_request[priority]` | enum when supplied: `low`, `normal`, `urgent`; omission uses the default `normal` (raw integer 1) |
| `repair_request[status]` | enum when supplied: `open`, `in_progress`, `resolved`, `cancelled`; omission uses the default `open` (raw integer 0) |
| `repair_request[requester_id]` | required id of an existing **student** user; a staff user or unknown id is a `422` validation error. The new/edit form only lists students |
| `repair_request[assignee_id]` | optional: blank means unassigned; otherwise must be the id of an existing **staff** user. Unknown, non-numeric or student ids are `422` field errors, not `500` |

Example create parameters:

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

Example update parameters (same permitted keys; omitted keys keep their stored value, except an explicit
blank `assignee_id` which unassigns):

```text
repair_request[status]=resolved
repair_request[priority]=normal
repair_request[assignee_id]=3
repair_request[description]=The tap washer was replaced and the leak is fixed.
```

Request validation errors use field keys `:title`, `:room`, `:description`, `:category`, `:priority`,
`:status`, `:requester` and `:assignee`. Visible field-error ids are e.g.
`repair_request_title_error`, `repair_request_requester_error`, `repair_request_assignee_error`, and
`aria-describedby` points to the same id. The full error messages also appear in `.form-errors`.

## RepairUpdates routes

Seven RESTful routes (`resources :repair_updates`); `PUT` is accepted as an alias of `PATCH` by Rails.
A note is always attached to one repair request and authored by one staff member.

| Method and path | Action | Example request | Success response | Failure responses |
| --- | --- | --- | --- | --- |
| `GET /repair_updates` | `repair_updates#index` | `GET /repair_updates?author_id=3&sort=oldest&page=1` (all optional) | `200 OK`; page with `<turbo-frame id="repair_updates_list">` containing author/sort filter, up to 5 note cards per page (1 for seed author `3`, Wang Fang), pagination summary (`Page 1 of 1` for this example) | Invalid `author_id`/`sort`/`page` fall back as described above (`200`) |
| `GET /repair_updates/new` | `new` | `GET /repair_updates/new?repair_request_id=2` (query optional) | `200 OK`; new form inside `<turbo-frame id="repair_update_form">`; a valid `repair_request_id` preselects that request, invalid values are ignored; author options are staff only | n/a |
| `POST /repair_updates` | `create` | `POST /repair_updates` with `repair_update[...]` form parameters (example below) | `302 Found` to `/repair_requests/:repair_request_id#repair_updates` with flash “Repair note was added.” | `422` re-rendered form with `.form-errors`, visible field errors and retained input; unknown request/author or non-staff author are `422`, not `500` |
| `GET /repair_updates/:id` | `show` | `GET /repair_updates/1` | `200 OK`; note body, author, parent request link, Edit/Delete controls | `404 Not Found` for a missing id |
| `GET /repair_updates/:id/edit` | `edit` | `GET /repair_updates/1/edit` | `200 OK`; persisted values in `<turbo-frame id="repair_update_form">`; `_method=patch` form | `404 Not Found` for a missing id |
| `PATCH /repair_updates/:id` (`PUT` also accepted) | `update` | `PATCH /repair_updates/1` with `repair_update[...]` parameters | `302 Found` to `/repair_requests/:repair_request_id#repair_updates` with flash “Repair note was updated.” | `422` re-rendered form with errors and retained input, stored note unchanged; `404` for a missing id |
| `DELETE /repair_updates/:id` | `destroy` | `DELETE /repair_updates/1` (HTML) or `DELETE /repair_updates/1?stream=list&author_id=3&sort=newest&page=1` with `Accept: text/vnd.turbo-stream.html` | HTML: `302 Found` to `/repair_requests/:repair_request_id#repair_updates` with flash “Repair note was deleted.”; the request remains. Stream (`stream=list`): `200 OK`, `text/vnd.turbo-stream.html`, elements from `destroy.turbo_stream.erb` above | `404 Not Found` for a missing id. A Turbo Stream `Accept` without `stream=list` gets the HTML `302` redirect |

### RepairUpdate parameters and validation

`repair_update` is the required parameter wrapper. Permitted keys:

| Parameter | Rules |
| --- | --- |
| `repair_update[repair_request_id]` | required id of an existing `RepairRequest`; unknown/non-numeric ids are `422` field errors |
| `repair_update[author_id]` | required id of an existing **staff** user; student, unknown or non-numeric ids are `422` field errors |
| `repair_update[body]` | required text, maximum 2000 characters |

Example create parameters:

```text
repair_update[repair_request_id]=2
repair_update[author_id]=3
repair_update[body]=Plumber visited this morning and unblocked the main drain.
```

Example update parameters:

```text
repair_update[repair_request_id]=2
repair_update[author_id]=3
repair_update[body]=Plumber visited this morning; the drain is clear and the water is flowing normally.
```

Validation errors are attached to field keys `:body`, `:author` and `:repair_request`. Visible field-error
ids are `repair_update_body_error`, `repair_update_author_error` and
`repair_update_repair_request_error`, again paired with `aria-invalid`/`aria-describedby` and the
`.form-errors` summary.

## Error representation

Track B deliberately has no JSON error envelope. Its single error representation is:

1. **Validation failure (`422`)**: HTML new/edit form with the same frame id; `.form-errors` lists
   `record.errors.full_messages`; each offending field has its own `.field-error` (`<p id="...">`),
   and the input carries `aria-invalid="true"` plus `aria-describedby`. `form_with` is bound to the same
   unsaved record, so entered values (title, room, description, selects, note body, etc.) are retained.
   Request key mistakes map to the association error key (`requester`, `assignee`, `author`,
   `repair_request`) so the error appears beside the right select.
2. **Missing record (`404`)**: Rails returns its standard not-found response; no record data is rendered.
3. **Turbo Stream delete**: success returns `<turbo-stream>` elements with the fixed targets listed
   above and a visible flash notice; no redirect body is returned for that request.

There is no authentication or role-based access control in Task 6, so `401`/`403` responses are not part
of this version of the contract. Role rules enforced here are domain validations: requester must be a
student, assignee must be staff (or blank), and note authors must be staff. Unknown HTML routes get the
normal Rails `404`.

## Task 6 verification map

| Requirement | Where it is satisfied | Evidence |
| --- | --- | --- |
| Migrations/schema, primary keys, timestamps, types, NOT NULL | `db/migrate/20261221175216_enforce_task6_integrity.rb`, `db/schema.rb`, existing migrations | `docs/data-model.md`, `test/models/database_integrity_test.rb` |
| Explicit foreign-key `ON DELETE`, unique indexes, filter/sort indexes, CHECK constraints | same migration and schema | `test/models/database_integrity_test.rb` (metadata + raw SQL behaviour) |
| ER diagram and per-table description | `docs/er-diagram.svg`, `docs/er-diagram.png`, `docs/data-model.md` | reviewed diagram and schema comparison |
| Full CRUD for both public resources | `config/routes.rb`, both controllers and views | `test/integration/repair_requests_test.rb`, `test/integration/repair_updates_test.rb` |
| Frames, Turbo Stream templates and fixed ids | list/form partials and `destroy.turbo_stream.erb` templates | integration assertions and browser checks |
| Pagination, one filter and one sort per collection | controllers + `app/models/paginator.rb` + list partials | request tests and `docs/data-model.md` index coverage |
| Strong parameters, validations, `422` with field details and retained values | both controllers + `RepairRequest`/`RepairUpdate` models + shared form partials | 422 requests in both integration test files |
| No N+1 on index actions | `includes(...)` in both controllers | query-count tests in both integration test files |
| Route documentation and example requests | this file + README route reference | link checks |
| Full test run output | `docs/test-run.txt` | captured from `bin/rails test` |

The repository link, ER diagram, route reference and full test-run output for Task 6 are the four items
to hand in through Teams: <https://github.com/zhangbo20050913-crypto/-dormfix>.
