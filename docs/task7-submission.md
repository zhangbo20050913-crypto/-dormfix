# Task 7 Submission — Client Development

- **Project:** DormFix — Dormitory Repair Request Desk
- **Author:** Zhang Bo
- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **Track:** B — Rails 8.1 + Turbo (single server-rendered Rails app; no separate client/API)

## Implemented screens

| # | Screen | Route | What is implemented |
| --- | --- | --- | --- |
| 1 | Repair requests list | `/` · `/repair_requests` | Summary counters, status + priority filters, newest/oldest sort, pagination (5 per page), URL query sync, frame-only refresh, loading/empty/error states, View/Edit/confirmed Delete (in-place stream delete) |
| 2 | Repair request detail | `/repair_requests/:id` | Request details, requester/assignee, related repair notes with author/time/body; Edit/Delete request; Add/View/Edit/Delete notes |
| 3 | Repair request form (new/edit) | `/repair_requests/new` · `/repair_requests/:id/edit` | Labelled controls, client-side required/length validation with inline messages, server 422 field errors, in-flight submit lock (`Saving…`), success flash |
| 4 | Repair notes list | `/repair_updates` | Staff author filter, newest/oldest sort, pagination, URL query sync, frame refresh, loading/empty/error states, confirmed in-place delete |
| 5 | Repair note form (new/edit) | `/repair_updates/new` · `/repair_updates/:id/edit` | Request pre-selection from detail, staff-only author, body validation, submit lock, success flash |
| 6 | Repair note detail | `/repair_updates/:id` | Note body with related author and parent request link; Edit/Delete note |

### Screenshots

All screenshots were captured from the running development app with the seed data
(`bin/rails db:setup`) on Chrome 158; the mobile view is 390×844.

1. **Repair requests list** — filters, sorting, cards, pagination

   ![Repair requests list](screenshots/01-repair-requests-list.png)
2. **Repair request detail** — record + related repair notes

   ![Repair request detail](screenshots/02-repair-request-detail.png)
3. **Repair request form with client validation** — inline field errors and focus

   ![Repair request validation](screenshots/03-repair-request-validation.png)
4. **Repair notes list** — author filter, sort, cards, pagination

   ![Repair notes list](screenshots/04-repair-notes-list.png)
5. **Repair note form** — prefilled parent request; staff-only author select and body textarea

   ![Repair note form](screenshots/05-repair-note-form.png)
6. **Repair note detail** — note with parent request and author

   ![Repair note detail](screenshots/06-repair-note-detail.png)
7. **Error/retry state** — readable failure message and Retry action

   ![Error state with retry](screenshots/07-error-retry.png)
8. **Mobile layout (390 px)** — single-column responsive queue

   ![Mobile repair requests list](screenshots/08-mobile-repair-requests.png)
9. **Loading state** — `aria-busy` list frame with visible update message and dimmed cards

   ![Loading frame state](screenshots/09-loading-state.png)

The full screen-by-screen manual walkthrough record (screen, action, expected outcome, observed result)
is in [`task7-walkthrough.md`](task7-walkthrough.md).

## Client behaviour summary

- **Routing:** Rails routes for list/detail/new/edit for both resources; no SPA client router.
- **Server communication:** Rails controllers + Turbo Frames/Streams; Stimulus controllers perform no
  hand-written `fetch` or JSON parsing. `form_validation_controller.js` adds progressive client
  validation; `app_feedback_controller.js` centrally handles in-flight submit locks (`Saving…` /
  `Applying…`), readable error panel + **Retry**, loading state and focus restoration.
- **Single source of truth:** server-rendered HTML/frames/streams; loading, empty and error states are
  explicit. Partial list filter/sort/pagination/delete updates do not reload the full page; frames stay
  scoped and usable after create, update and delete.
- **Forms:** client-side required/length validation with inline errors and focus; server-side errors
  shown next to fields with retained values; submit disabled during requests; flash confirmation on
  success.
- **Delete:** confirmation dialog for both requests and notes.
- **Accessibility & responsiveness:** semantic landmarks/headings, labelled form controls, visible
  `:focus-visible` styles, `aria-invalid`/`aria-describedby`, `aria-busy`, live flash, skip link,
  reduced-motion treatment for the spinner, 390 px mobile layout without horizontal overflow.
- **Quality:** normal browser flows produce no console errors or warnings; failed requests show a
  readable message with a working Retry; automated Headless-Chrome system tests cover main flows.

## Run instructions

Prerequisites: Ruby 4.0.10 (Bundler 4.0.20), Node.js 26.15.0 + npm, Git; Chrome/ChromeDriver only for
the system tests. SQLite is embedded through the `sqlite3` gem.

```bash
git clone https://github.com/zhangbo20050913-crypto/-dormfix.git dormfix
cd dormfix
bundle install
npm ci
bin/rails db:setup
bin/dev
```

Open <http://127.0.0.1:3000> (request queue), <http://127.0.0.1:3000/repair_updates> (repair notes), or
<http://127.0.0.1:3000/repair_requests/new>. `bin/dev` starts the Rails server and esbuild watcher.
Without Foreman, run `npm run build -- --watch=forever` and `bin/rails server` in two terminals.
In Windows PowerShell, use `ruby bin/rails ...` for Rails commands (or run Git Bash/WSL for
`bin/dev`). Seed accounts are demo identities; sign-in is outside Tasks 5–7.

Tests and checks:

```bash
bin/rails test              # server suite: 80 runs, 703 assertions, 0 failures
npm run build               # make sure the current JS bundle is built
bin/rails test:system       # Headless Chrome: 11 runs, 144 assertions, 0 failures
bin/rubocop                 # 43 files, no offenses
bin/brakeman --no-pager     # 0 errors / 0 warnings
```

Captured outputs: [`task7-test-run.txt`](task7-test-run.txt) ·
[`system-test-run.txt`](system-test-run.txt). Full route/API details remain in
[`route-contract.md`](route-contract.md), screenshots are in [`screenshots/`](screenshots/), and the manual
walkthrough table is in [`task7-walkthrough.md`](task7-walkthrough.md).
