# DormFix — Task 8 Walkthrough Voiceover Script

**Author:** Zhang Bo · **Language:** English · **Runtime:** target 8–9 minutes (TTS preview 8.04 minutes)

录制提示（中文，不朗读）：
1. 下面表格/小节中的英文 Narration 是唯一需要朗读的内容；标题、画面提示、时间都是给您看的。
2. 目标总时长约 8–9 分钟（预览配音约 8 分 02 秒；正式录音自然语速即可，只要最终在 5–10 分钟内）。各段可单独录音，建议文件名：01-title、02-problem、03-data、04-flow、05-server、06-frontend、07-demo-filter、08-demo-validate-create、09-demo-edit-delete、10-demo-notes、11-tests、12-improvements（mp3 / wav / m4a 均可）。
3. 如果整篇一次录完也可以：每节之间停约 1 秒，我们会按分段时间对齐画面。
4. 不需要照着预览配音的速度赶；我们会用您的声音重新对齐并生成最终视频。尽量在安静房间、手机或麦克风靠近嘴边录制，避免喷麦和背景噪声。
5. 录完后把音频文件（或压缩包）发给我；我替换预览配音、生成最终 MP4，再把最终视频交给您上传为 unlisted（公开链接、无需申请访问），最后把链接填入 README 与 Teams。

## Segment map

| # | Segment | Target | Suggested file | Screen / action (do not read) |
| --- | --- | --- | --- | --- |
| 01 | Title and introduction | ~0:20 | 01-title | Title slide — DormFix, Task 8 final walkthrough |
| 02 | Problem and target users | ~0:37 | 02-problem | Problem and users slide — scattered reports, students, maintenance staff, three core user stories |
| 03 | Data model and ER diagram | ~1:06 | 03-data | ER diagram slide — users, repair_requests and repair_updates relationships, constraints and indexes |
| 04 | One request flow: creating a repair request | ~1:11 | 04-flow | Request flow slide — browser form → POST /repair_requests → controller → model → SQLite → 302 detail |
| 05 | Server contract decisions | ~1:10 | 05-server | Server contract slide — REST routes, response statuses, validation errors, frames and streams, query whitelist |
| 06 | Key frontend decisions | ~1:00 | 06-frontend | Frontend decisions slide — server HTML as source of truth, Turbo Frames/Streams, two Stimulus controllers, accessibility |
| 07 | Live demonstration — frame filters and URL state | ~0:18 | 07-demo-filter | Live app at /repair_requests — select Status Open, Priority Urgent, Order Oldest first, click Apply filters |
| 08 | Live demonstration — validation error and create | ~0:24 | 08-demo-validate-create | Live app — submit empty new request (inline validation errors), fill fields, submit, land on detail page |
| 09 | Live demonstration — edit, assign and streamed delete | ~0:19 | 09-demo-edit-delete | Live app — edit the new request (assign Wang Fang, set In progress), save; then delete it from the queue with confirmation |
| 10 | Live demonstration — repair notes CRUD | ~0:26 | 10-demo-notes | Live app — open Shower drain is blocked, add a note as Wang Fang, edit it, then delete it with confirmation |
| 11 | Test suite and quality gates | ~0:34 | 11-tests | Testing slide — server suite 80 tests / 703 assertions; Headless Chrome 11 system tests / 144 assertions; RuboCop and Brakeman |
| 12 | What I would improve next | ~0:36 | 12-improvements | Improvements and closing slide — authentication and ownership, photos and notifications, real-time broadcasts, deployment and broader coverage |

## Narration script

### 01 · Title and introduction · ~0:20

**File:** `01-title` · **On screen (do not read):** Title slide — DormFix, Task 8 final walkthrough

**Read aloud:**

> Hello, I'm Zhang Bo, and this is my final walkthrough of DormFix: a dormitory repair request desk built with Ruby on Rails, Turbo and SQLite. I will cover the problem, the data model, one request flow, the server and frontend decisions, a live demonstration, the test suite, and what I would improve next.

### 02 · Problem and target users · ~0:37

**File:** `02-problem` · **On screen (do not read):** Problem and users slide — scattered reports, students, maintenance staff, three core user stories

**Read aloud:**

> Broken sockets, blocked showers and loose furniture are usually reported in dormitory group chats or on paper. Requests get lost or duplicated, and students cannot see what happens next. DormFix gives each dormitory one shared queue where students can report a fault and follow its progress, while residence and maintenance staff can triage, assign and resolve requests. Our target users are dormitory students and maintenance staff. The core stories are: a student submits a repair request; staff filter by status and priority and assign urgent work; and a student edits or cancels an open request while following repair notes.

### 03 · Data model and ER diagram · ~1:06

**File:** `03-data` · **On screen (do not read):** ER diagram slide — users, repair_requests and repair_updates relationships, constraints and indexes

**Read aloud:**

> Now the data model. DormFix has three tables: users, repair requests and repair updates. Users are students or staff, with a name, a role and a normalized, unique email. A repair request belongs to one requester, a student, and optionally to one assignee, a staff member. It stores a title, room, category, description, priority and status. A repair update is a progress note that belongs to one request and one staff author, with a body. The relationships are one-to-many: a user can submit many requests and author many notes, while a request can have many updates. At database level, all foreign keys declare explicit delete actions: deleting a requester or a note author is restricted, deleting an assignee sets the assignment to null, and deleting a request cascades to its notes. Check constraints validate roles, categories, priorities and statuses, unique indexes enforce email uniqueness, and composite indexes cover every filter and sort. Counts such as notes per request are computed from the relationship, not stored twice.

### 04 · One request flow: creating a repair request · ~1:11

**File:** `04-flow` · **On screen (do not read):** Request flow slide — browser form → POST /repair_requests → controller → model → SQLite → 302 detail

**Read aloud:**

> Let me follow one feature end to end: creating a repair request. The client opens GET /repair_requests/new. RepairRequestsController builds a new request and loads students for the requester select and staff for the optional assignee select. The form is wrapped in a Turbo Frame and enhanced by a small Stimulus validation controller. When the user submits, the browser checks obvious errors first. If the input is valid, Turbo sends POST /repair_requests with the nested request parameters and CSRF token. The router reaches the create action, where strong parameters permit only the defined fields. The RepairRequest model validates required fields, lengths and enum values, and applies role rules: the requester must be a student, and the assignee must be an existing staff member. If valid, Active Record inserts one row into SQLite; the database enforces not-null, check and foreign-key rules again. On success, the controller returns a 302 redirect to the detail page with a flash message. On failure, nothing is saved: a 422 response re-renders the form with field-level errors and the entered values intact.

### 05 · Server contract decisions · ~1:10

**File:** `05-server` · **On screen (do not read):** Server contract slide — REST routes, response statuses, validation errors, frames and streams, query whitelist

**Read aloud:**

> DormFix follows Track B: server-rendered Rails plus Turbo, with no JSON API. Both resources, repair requests and repair updates, expose seven RESTful routes with plural names and snake_case parameters. Successful creates and updates redirect with 302 and a flash notice. Validation failures return 422 HTML with one error format: a summary, a field-level message beside each offending input, ARIA invalid attributes, and retained values. Missing records return 404. Collections accept page, a whitelisted sort, and status plus priority for requests or author for notes. Pages hold five records, invalid query values fall back safely, and index actions eager load associations to avoid N-plus-one queries. Deleting redirects for HTML, or returns a Turbo Stream when the list stream is requested and Turbo Stream is negotiated, updating the list frame, counters and flash. The four fixed frames are repair_requests_list, repair_request_form, repair_updates_list and repair_update_form.

### 06 · Key frontend decisions · ~1:00

**File:** `06-frontend` · **On screen (do not read):** Frontend decisions slide — server HTML as source of truth, Turbo Frames/Streams, two Stimulus controllers, accessibility

**Read aloud:**

> On the frontend, Rails routes render every screen, and server HTML is the single source of truth. I did not add a second client store or hand-written fetch layer. Turbo Frames keep list updates local: filters, sorting and pagination submit query parameters, advance the URL and replace only the list frame. Turbo Streams remove items in place while keeping the current filter and page. Two small Stimulus controllers add progressive enhancement. Form validation shows inline required and length errors, focuses the first invalid field and leaves the server authoritative. The feedback controller disables submit buttons while a request is in flight, shows a loading indicator when a frame is busy, preserves focus after updates, and catches network, server and missing-frame failures with one readable error panel and a working Retry button. Delete actions require confirmation. The responsive layout uses labelled controls, visible focus states, ARIA attributes and reduced-motion support.

### 07 · Live demonstration — frame filters and URL state · ~0:18

**File:** `07-demo-filter` · **On screen (do not read):** Live app at /repair_requests — select Status Open, Priority Urgent, Order Oldest first, click Apply filters

**Read aloud:**

> Now let me show the running application. On the repair request queue, I can filter by status and priority and change the order. I will choose Open, Urgent and Oldest first, then apply the filters. Only matching requests remain, the URL updates with the query parameters, and only the list frame refreshes.

### 08 · Live demonstration — validation error and create · ~0:24

**File:** `08-demo-validate-create` · **On screen (do not read):** Live app — submit empty new request (inline validation errors), fill fields, submit, land on detail page

**Read aloud:**

> Next, I will create a new request. If I submit the empty form, client-side validation shows inline messages for the required fields and moves focus to the title, so nothing is sent yet. I will fill in a leaking kitchen tap, choose its room, category, requester and priority, and add a description. When I submit, the request is saved, and I land on its detail page with a confirmation message.

### 09 · Live demonstration — edit, assign and streamed delete · ~0:19

**File:** `09-demo-edit-delete` · **On screen (do not read):** Live app — edit the new request (assign Wang Fang, set In progress), save; then delete it from the queue with confirmation

**Read aloud:**

> From the detail page I can edit the request. I will assign it to Wang Fang, move it to In progress and save. The page now shows the assignee and status with a confirmation. When a request is no longer needed, deleting from the queue asks for confirmation; a Turbo Stream removes just that card and updates the totals in place.

### 10 · Live demonstration — repair notes CRUD · ~0:26

**File:** `10-demo-notes` · **On screen (do not read):** Live app — open Shower drain is blocked, add a note as Wang Fang, edit it, then delete it with confirmation

**Read aloud:**

> Finally, let us follow the repair notes. I will open the seeded request, Shower drain is blocked, and add a note. I choose Wang Fang as the author and say that the plumber visited and cleared the drain. After saving, the note appears in the request history. I can edit the note, and then delete it with confirmation; both actions return me to the same request with a flash message. The detail page always shows the request together with its related notes.

### 11 · Test suite and quality gates · ~0:34

**File:** `11-tests` · **On screen (do not read):** Testing slide — server suite 80 tests / 703 assertions; Headless Chrome 11 system tests / 144 assertions; RuboCop and Brakeman

**Read aloud:**

> Testing is automated at two levels. The server suite runs with bin/rails test: 80 tests and 703 assertions covering models, constraints, every route, validation, filters, pagination and Turbo markup. The client is covered by 11 real Headless Chrome system tests with 144 assertions: CRUD, validation, loading, failure recovery and browser console logs. Both suites pass with zero failures. RuboCop reports no offenses across 43 files, and Brakeman reports no security warnings.

### 12 · What I would improve next · ~0:36

**File:** `12-improvements` · **On screen (do not read):** Improvements and closing slide — authentication and ownership, photos and notifications, real-time broadcasts, deployment and broader coverage

**Read aloud:**

> If I continued this project, I would improve it in four areas. First, I would add real authentication and per-user ownership rules, because the current demo uses seeded identities. Second, I would let students attach photos and send status-change notifications by email, with overdue-service indicators. Third, I would add live Turbo Stream broadcasts so several staff members can watch the same queue update in real time. Finally, I would add continuous deployment with PostgreSQL, broaden accessibility and browser coverage, and tune larger data sets with profiler-guided indexes. Thank you for watching.

---

**End of script.** After recording, send back the audio files. The video will be synchronized to your voice, and the final unlisted link will be added to the README before the Teams submission.
