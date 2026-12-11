# Historical PG implementation notes

This file records an earlier seeded demo and its implementation work. Its feature claims, file references and commit IDs are historical notes, not current deployment evidence or production sign-off. Use [README.md](README.md) for the current application and [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) for verified setup and remaining work.

## Earlier demo snapshot

The earlier notes reported 20 seeded students, 24 payments, 15 complaints, 5 room-change requests, 14 announcements, 10 maintenance entries and 84 food-menu rows, with 11 bed assignments across 420 beds. These are historical fixture counts, not expected counts for the new installation. No historical login credentials are reproduced here.

## Historical technical notes

1. **`/admin/rooms` and `/admin/students` were broken** (`Failed to load: [object Object]`). PostgREST ambiguous-FK error between students↔beds — fixed by hinting the FK name (`beds!students_bed_id_fkey`, `students!fk_beds_student`).
2. **`MaskedInput` ate digits past 8** — the masked display string was being passed back to the input value. Rewrote with `type="password"` so masking is purely visual.
3. **Error banners showed `[object Object]`** — Supabase errors aren't `Error` instances. New `pgError(error, ctx)` helper across **all 51 throw sites** in the 12 data modules.
4. **`replaceAll` TS lib mismatch** — bumped `tsconfig.json` lib from ES2020 → ES2022 so modern string methods compile.

## Historical feature catalogue

### Cross-cutting
1. **"All buildings" cross-tenant view** + per-row building tags
2. **Per-building dropdown** in sidebar with persisted choice in localStorage
3. **`pgError` helper** — Supabase errors now show actual message + code + hint
4. **Sonner toast notifications** — replaced 29 `alert()` calls with `toast.error/success`
5. **Mobile-responsive hamburger nav** in both Admin + Student layouts
6. **Responsive grids** — `grid-cols-4` becomes `1 → sm:2 → lg:4` everywhere
7. **Terracotta theme** (`#B85138` primary) + Inter font + "PG" wordmark

### Admin Dashboard
8. **Activity feed widget** — chronological merge of payments + complaints + room requests + new admissions
9. **Quick actions panel** — 4 link tiles (Add student / Record payment / Post notice / Log expense)
10. **Per-building snapshot table** when in "All Buildings" mode

### Students
11. **Searchable + filterable students table** (search + fee-status filter chips)
12. **Fee status badge** with inline due amount per row
13. **`Unit · Bed` display** in Bed column instead of raw `#bedid`
14. **CSV export** of filtered rows (header + masked Aadhaar)
15. **Redesigned Add Student form** — sectioned (Personal / Academic / Identity / Hostel placement / Notes), centered modal, building + free-bed picker that auto-creates fee_structure
16. **`PhoneActions`** on each row — click-to-call + WhatsApp deep-link
17. **Bulk fee reminder modal** — send WhatsApp to every Pending student with editable template, staggered popups
18. **Allotment letter** — print-friendly letter generated from each student's view modal

### Rooms
19. **Unit search + vacancy filter chips** (50 Chalapathi flats no longer unscrollable)
20. **Bed assignment dialog** filtered to current building's free beds + unassigned students

### Payments
21. **Searchable student picker** with fee status pills + balance in each row
22. **"Pay full balance" quick-fill** + overpayment warning
23. **Mode + date filters + table search**
24. **Receipt button per row** — opens print-friendly modal; auto-shows after a new payment

### Settings
25. **Per-building fee editor** (yearly + electricity + non-refundable)
26. **Physical structure editor** — FlatsForm (Chalapathi), VillasForm, FloorStackForm (Stanza/Siddha) using bulk-creation helpers; plus editable `planned_capacity`

### Auth & Onboarding
27. **First-login `ChangePasswordModal`** (mandatory until set) in both layouts
28. **Student access provisioning** — the earlier demo used bulk provisioning. Current provisioning uses an individual initial password per resident; see `supabase/STUDENT_AUTH_PROVISIONING.md`.
29. **`scripts/seed.mjs`** with `--force` idempotency for clean reseed
30. **Visitor log feature** — new schema + page + nav + CRUD with "Mark exited" action

### Utilities
- **`scripts/health-check.mjs`** — curls every important query and reports pass/fail
- **`scripts/provision-auth.mjs`** — current scoped provisioning requirements are documented in `supabase/STUDENT_AUTH_PROVISIONING.md`.
- **`scripts/seed.mjs`** — full test data seed (idempotent + `--force`)
- **WhatsApp helpers** (`src/app/lib/whatsapp.ts`) + dialer/WA action component
- **Outstanding dues widget** (top-N students by balance with WhatsApp action)
- **Monthly collections chart** (no external library — pure div bars)

## Current access and setup

Start the current project using [START-HERE.md](START-HERE.md). Open `/admin/login` and use the selected owner's email and the password chosen privately during owner setup. There is no shared repository password. Provision any additional staff or resident account individually through the documented current flows.

The current backend is Supabase. Its active migration history, owner configuration, access policies and remaining catalogue/Auth/deployment work are described in [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) and [docs/client-release.md](docs/client-release.md). Earlier seed, bulk-reset and migration-replay instructions do not apply to this initialized project.

## Historical caveats

The earlier implementation notes mentioned browser popup limits for bulk WhatsApp reminders and a large frontend bundle. Current validation results and access-control behavior are recorded separately in the current release documents. Former account-specific cleanup advice and permissive-policy instructions have been retired.

## Local frontend commands

```powershell
pnpm install --frozen-lockfile
pnpm dev
pnpm typecheck
pnpm build
```

For database or Auth rehearsal, use the explicitly disposable setup in `docs/client-release.md`.

## Historical source commits

These IDs were recorded in the earlier source repository; they do not describe the current branch of this repository.

```
1eb0be3 feat: agents A/F/G/H wave - 9 more advanced features
1ce739d feat: OutstandingDuesWidget + MonthlyCollectionsChart + lib bump
cef0b2f chore: health-check script + 0006 student extras migration
aac3dd8 feat: building structure helpers + activity feed + phone actions + receipt + docs
0b0f5c9 feat: PaymentReceipt component + Vercel deploy guide
a0090ed feat: mobile-responsive sidebar in Admin/Student layouts
79aee01 feat + chore: pgError across all data modules + seed + auth provisioning
054d36e feat: first-login Change Password modal in both layouts
0375f0c fix: students/beds queries - disambiguate the two students<->beds FKs
… and earlier
```
