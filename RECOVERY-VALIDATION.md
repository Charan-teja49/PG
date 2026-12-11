# PG Updated: validation and setup status

## Created and configured

- Organization: Charan-teja49's Org.
- New project: PG Updated, reference `komfsxinvkavtnutvbqd`, region `ap-south-1` (Mumbai).
- Supabase reported the project ACTIVE_HEALTHY.
- New API URL: `https://komfsxinvkavtnutvbqd.supabase.co`.
- The generated public publishable key was configured in the private ZIP's `.env.local`. Git excludes local environment files; a clone requires the setup described in README.md. No privileged key is included in this repository.
- Development port: 5174. Build preview port: 4174. Local-only Supabase CLI project name: pg-release-updated.

The old project `egedgyagfqdamzconjek`, its data, keys and deployment were not modified. The previous ZIP was preserved byte-for-byte. No old users or customer records were copied.

## Installed database

The new project was verified empty before setup. These two migrations were applied successfully, and the local filenames match their exact server-recorded versions:

1. `20261210181256_pg_updated_baseline.sql`
2. `20261210181647_harden_internal_functions.sql`

The baseline reproduces the original 18 ordered source migrations without their historical demo data. Those source files and hashes are retained under `supabase/history` outside active migrations.

The database has 18 public application tables, all with row-level security enabled. It includes generic configuration and algorithm defaults and a private document bucket. Before owner setup, a read-only count confirmed zero Auth users, owners, admins, students and buildings. That count is a historical observation of the initial empty installation.

The small hardening migration pins helper name resolution and removes unnecessary direct access to internal/trigger functions. It preserves the authorized application RPCs and public price/vacancy projections.

## Owner setup — 11 December 2026

The selected owner account is configured. Database readback confirmed exactly one installation-owner record, a matching active admin profile with role `super` and no assigned-building restriction, and a confirmed Auth email linked by the same UUID. No owner email, Auth UUID or password is included in these setup documents.

The user chose the password privately in the dashboard; it was not read or changed during the profile linkage. Buildings, residents and payments still have zero records. The older project remains unchanged.

Authenticated frontend sign-in has not been tested. After starting the app, the owner can open `/admin/login` with the selected email and the password they chose. Database linkage verification does not establish that the operational frontend workflows have passed.

## Installed functions

| Function | Gateway JWT check | Status |
| --- | --- | --- |
| provision-admin | Enabled | Active |
| provision-student | Enabled | Active |
| reset-admin-password | Enabled | Active |
| resident-document | Enabled | Active |
| recover-access | Disabled for the pre-login OTP flow | Active |

The four privileged handlers also validate the caller and database-backed authorization themselves. The public recovery handler requires a verified provider code before a password change. Its recovery channels remain disabled until their provider/feature configuration is completed.

## Smart Allocation loading repair

The reported Windows error was **Failed to fetch dynamically imported module**, naming `src/app/pages/admin/IntelligentPGModule.tsx`. The original module returned HTTP 200 in a clean local development check, so the exact Windows failure has not been reproduced or attributed to a confirmed cause. The download and module import paths were checked; no missing source file or undeclared dependency was found.

Smart Allocation now uses a static route import, matching the other admin pages and removing its separate navigation-time module import. A route error boundary offers **Reload page** and **Back to dashboard**. `REFRESH-UPDATED-PG.cmd` starts the normal launcher with `--refresh-cache`, which passes Vite's `--force` option to rebuild its dependency cache. This repair changes frontend loading and local startup only; it requires no database migration, key replacement or owner-account change.

Use [SMART-ALLOCATION-FIX.md](SMART-ALLOCATION-FIX.md) for the full-folder and four-file patch steps. The Windows launchers have not been executed on the user's laptop, and no authenticated Smart Allocation GUI workflow has been verified. A generic browser error screenshot alone cannot identify a remaining cause; the first red Vite terminal error or the failed network response is needed.

Repair verification on 11 December 2026 passed TypeScript checking and the production build. A fresh, isolated Vite cache served 24 JavaScript module requests and the Smart Allocation route with HTTP 200, including the complete page dependency graph. The transformed router contains the normal startup import instead of a dynamic page import. A server-rendered React Router fault fixture confirmed the recovery screen, retained admin navigation, dashboard access, and omission of raw diagnostic details. These checks are recorded in `docs/verification/smart-allocation-loading.json` and `docs/verification/smart-allocation-boundary.json`; they do not represent a signed-in browser test on the user's laptop.

## Verification completed

- Frozen-lockfile dependency installation, TypeScript checking and production compilation passed.
- Existing local PGlite tests passed for the fresh baseline and the historical upgrade path. Added checks confirmed protected helper access, timestamp/occupancy triggers and anonymous access only to intended public projections.
- The compiled frontend contains the new Supabase URL and neither old hosted backend URL.
- Frontend HTTP startup smoke checks returned 200 for `/`, `/admin/login`, `/student/login` and `/admin/smart-allocation`. This checks serving and routing fallback, not authenticated user journeys.
- New hosted Auth health returned 200.
- Public building-price and room-availability endpoints returned 200 with empty lists, as expected for a fresh catalogue.
- Anonymous access to the protected pg_config table returned 401.
- Empty POST requests without a user login returned 401 from all four privileged functions. These checks created no users or records.
- The recovery function rejected GET with 405. Browser preflight checks for document and recovery endpoints returned 200 with the required headers.
- Missing frontend settings were rejected, a publishable-key format was accepted and a secret-key format was rejected by the launcher helper.

The production build still emits its inherited large-bundle warning. Compilation passed. The Windows `.cmd` launcher was reviewed but has not been executed on the user's laptop. Local smoke servers were stopped after verification.

## Intentional advisor findings

Supabase's advisor continues to flag two SECURITY DEFINER views: `public_building_prices` and `public_room_availability`. These are intentional SELECT-only, security-barrier public projections. They expose building names/prices and unit layout/capacity/occupancy, not resident identities, contact details, payments or documents. Anonymous reads of the underlying tables remain denied. Switching these views to invoker mode without redesign would break the public page; granting anonymous reads of the underlying tables would broaden access. [Advisor reference](https://supabase.com/docs/guides/database/database-linter?lint=0010_security_definer_view)

The advisor also flags seven authenticated SECURITY DEFINER interfaces. Five are guarded authorization helpers used by RLS, and two are the guarded rent/placement RPCs. Their callers and scope checks were reviewed; removing their EXECUTE grants would break intended authorized behavior. The unnecessary trigger-helper grant and mutable search-path findings were fixed. This is a documented assessment, not a claim that the advisor reports no findings. [Advisor reference](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable)

## Remaining installation work

1. Verify the configured owner's frontend sign-in and access to the admin portal. Owner creation and database linkage are complete; do not repeat the owner bootstrap.
2. Configure the new installation's buildings, rooms, beds, fees and contact details. The new database has no copied catalogue or customer records.
3. Finish hosted Auth settings: the health/settings check showed default public signup enabled and email auto-confirm disabled. The checked-in local config is not automatically applied to hosted Auth. Follow the owner/signup, secure email change, Site URL and redirect settings in the deployment guide before publishing the frontend.
4. Configure and verify email/SMS recovery providers only if wanted. Document collection and SMS remain disabled by default.
5. Perform authenticated end-to-end admission, allocation, rent, receipt and resident tests after catalogue setup. Those hosted workflows have not yet been exercised; owner database verification alone does not establish that they pass.

The frontend is prepared for local use and has not been published to Vercel, Cloudflare or the old site's domain. The complete source is maintained separately in `Charan-teja49/PG`; the old source repository is unchanged. Git publication is separate from frontend deployment.
