# DormFix — Task 8 Final Project Submission

- **Repository:** <https://github.com/zhangbo20050913-crypto/-dormfix>
- **Branch:** `main` · **Author:** Zhang Bo · **Stack:** Rails 8.1 + Turbo + SQLite

**Track:** B — Rails + Turbo (single server-rendered Rails application)

## Submission status

| Requirement | Status | Evidence |
| --- | --- | --- |
| Repository — final `main`, clean history, no secrets, no dead code | Complete | Clean linear history on `main`; no `.env`, master key or credentials in Git; unused generated `hello` Stimulus controller and placeholder locale entry removed; no project TODO/FIXME or commented-out project code |
| Working application — starts from fresh clone using README with seed data | Complete | `bundle install` → `npm ci` → `bin/rails db:setup` → `bin/dev`; seeds create 4 users, 5 repair requests and 3 repair notes |
| Tests — server green; client tests included | Complete | `bin/rails test`: 80 runs / 703 assertions / 0 failures; `bin/rails test:system` (real Headless Chrome): 11 runs / 144 assertions / 0 failures; RuboCop and Brakeman clean |
| Documentation — README, project brief, ER diagram, route reference | Complete | [README](../README.md), [project brief](project-brief.md) ([PDF](project-brief.pdf)), [data model](data-model.md) + [ER diagram](er-diagram.png)/[SVG](er-diagram.svg), [route contract](route-contract.md), [Task 7 walkthrough](task7-walkthrough.md) |
| Video — 5–10 min English screen recording with voice; unlisted link in README and Teams | Final MP4 ready; awaiting unlisted upload | Final English voiceover by the author, synchronized to the live browser demonstration and mixed into `DormFix_Task8_Walkthrough_ZhangBo.mp4`: 9:22, 1600×900, H.264/AAC, 22.5 MB. Voiceover script and shot list: [task8-video-script.md](task8-video-script.md). The final unlisted upload and public link are the remaining submission steps. |

## Pre-submission checklist

- [x] A fresh clone can be set up and started exactly as documented.
- [x] `.env.example` is current and no secrets are committed.
- [x] No leftover TODO code, commented-out blocks or stray application files.
- [x] Screenshots and links in the README match the current state (9 Task 7 screenshots, all linked; current badge and styling).
- [ ] The final video link opens for anyone with the link — **pending**. Upload the final voiced MP4 as an unlisted video, verify it opens without an access request, then replace the placeholder in this file and the Walkthrough video section of README and submit both links in Teams.

## Final flow and evidence

- **README run instructions:** Ruby 4.0.10 (Bundler 4.0.20), Node.js 26.15.0 + npm; SQLite embedded. Chrome/ChromeDriver only needed for system tests.
- **Seed data:** 4 users — students Lin Xiaoyu, Chen Mo and staff Wang Fang, Liu Qiang; 5 repair requests; 3 repair updates. Running `bin/rails db:seed` is idempotent.
- **Routes:** 7 RESTful routes for `repair_requests` and 7 for `repair_updates`; root `/` is the request queue and `/up` is the Rails health check. Full route matrix, query parameters, responses and error examples are in [route-contract.md](route-contract.md).
- **Client behaviour:** Turbo Frames/Streams plus two small Stimulus controllers for progressive validation and feedback/retry; nine screenshots with the manual user-story walkthrough are in [task7-walkthrough.md](task7-walkthrough.md).
- **Captured test evidence:** [task7-test-run.txt](task7-test-run.txt) (80 runs / 703 assertions) and [system-test-run.txt](system-test-run.txt) (11 real Headless-Chrome system tests / 144 assertions). Task 6 historical capture remains in [test-run.txt](test-run.txt).

## Deliverable

Submit the repository link and the final unlisted video link in Teams:

```text
Repository: https://github.com/zhangbo20050913-crypto/-dormfix
Video:      [final unlisted YouTube or shared-drive link — to be added after the final MP4 is uploaded]
```

The final video must open for anyone with the link without requesting access.
