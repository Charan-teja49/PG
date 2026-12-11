# Testing the current PG application

This is a checklist of checks to perform, not a report that they have passed. Read [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) for recorded results and [README.md](README.md) for the current setup. Start the app with `START-UPDATED-PG.cmd` or `pnpm dev`; the development address is `http://127.0.0.1:5174`.

## Accounts and test data

The selected owner account was configured separately. Sign in at `/admin/login` with that owner's email and privately chosen password. This repository contains no shared login password. Additional staff and resident accounts require individual provisioning under the current application rules.

Use a disposable environment and fictional records for workflows that create or change data. Configure its buildings, rooms and beds before expecting populated operational screens. An empty catalogue in a fresh installation is an expected state.

## Owner and admin checks

1. Sign in through **Admin Login** and reach `/admin`.
2. Open **Staff & Access**. The owner's row should show **Primary owner**, with its staff-management reset, disable and delete controls unavailable.
3. Check **All buildings** and any configured building filters. Dashboard totals should match that environment's actual records.
4. Open **Students**. Check searching, fee-status filters, masked export fields, and the admission form with a fictional resident.
5. Open **Rooms**. Check the configured hierarchy, vacancy display and ordinary bed-assignment flow.
6. Open **Payments**. Record an authorized fictional manual payment, verify its receipt and confirm the fee balance updates without a duplicate entry.
7. Check complaint progression, announcements, food menu, visitors and room-change requests with the intended roles.
8. Open **Smart Allocation**. The advisory page should load, generate one recommendation result and distinguish saved history from an unsaved preview. This feature does not assign beds.
9. Check superadmin-only **Settings** and building-staff access against [docs/permissions.md](docs/permissions.md).

## Resident checks

1. Provision a fictional resident with an individual initial password, following [supabase/STUDENT_AUTH_PROVISIONING.md](supabase/STUDENT_AUTH_PROVISIONING.md).
2. Sign in through **Student Login** with that account's mobile and initial password. Complete any required first-login password change using the current policy.
3. Check that the dashboard, room information, fee totals and payment history belong to that resident.
4. Submit a fictional complaint or room-change request and verify its status after staff action.
5. Check announcements, food menu and visitor requests for the resident's building.
6. Sign out and confirm protected pages require a new sign-in.

## Local regression and reset workflow

Run the documented local checks from [docs/client-release.md](docs/client-release.md). Database/Auth integration scripts require an explicitly disposable loopback installation and its own test settings. Historical bulk password reset and hosted reseed commands are not part of current setup.

For a frontend-only check:

```powershell
pnpm typecheck
pnpm build
```

Keep the Vite terminal open while using the app. When diagnosing a page-load failure, retain the first terminal error and failed browser request. Use the current permission guide for access expectations; old permissive-demo policies are not the current configuration.

## Historical fixture reference

The earlier test document assumed four seeded buildings, 20 students, 11 occupied beds out of 420, and 14 students with pending or partial balances. It also referred to fixed sample names, fees and receipts. Those values described an earlier demo; they are not acceptance criteria or login accounts for the new project.
