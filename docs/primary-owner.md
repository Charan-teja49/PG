# Primary owner rollout and recovery

Use one client-owned Supabase project per operator. The owner is the active superadmin explicitly linked by Auth UUID in installation_owner. Role alone only grants delegated administration.

## This PG Updated installation — 11 December 2026

The selected owner's confirmed Auth account, active global super-admin profile and singleton installation-owner linkage have been verified in the database. The owner uses the password they chose privately. Authenticated frontend sign-in has not yet been tested; do not repeat owner bootstrap to perform that check.

This project already has the active migrations `20261210181256_pg_updated_baseline.sql` and `20261210181647_harden_internal_functions.sql` installed. The combined baseline includes the historical owner-protection changes. Original migration files are archived under `supabase/history/original-migrations` for provenance and upgrade regression; do not replay them individually on this initialized project. Check the hosted migration history before any future schema change.

## Upgrade of another existing installation

1. Schedule a maintenance window, block application access including direct Data API and Edge requests, and drain in-flight requests. Hiding the frontend alone leaves old functions callable. Take a restorable database and Auth backup. Record the currently deployed function and frontend revisions.
2. Independently verify the customer's authority and the exact existing Auth UUID. Confirm that the admins row linked to it belongs to the same person, is active, and has the super role. Never select by creation order.
3. Compare the actual schema and applied versions with the selected release's migration plan. In the historical sequence, owner protection was introduced by `0012_primary_owner.sql`; that file is now archived and is not an instruction to replay old migrations on PG Updated. Preserve any existing owner assignment. An unassigned owner table blocks administrator updates and deletes until the verified owner is linked.
4. Replace provision-admin, provision-student and reset-admin-password together and install the matching frontend before reopening traffic.
5. Only when the verified installation has no owner assignment, run the following parameterized statement from a trusted database operator session, binding the verified UUID. Preserve an existing owner assignment. The primary key permits a single assignment; a duplicate assignment is an error.

```sql
insert into public.installation_owner(auth_user_id) values ($1::uuid);
```

6. Verify the owner can sign in and open the portal, the delegated super sees the protected badge, and the delegated super can manage a fictional ordinary staff account on staging. Reopen only after checking the release on the disposable installation.

## Fresh installation

For a genuinely empty new installation, apply the release's active migration set before exposing the project. The combined baseline excludes historical demo data; original demo SQL remains under `supabase/demo` for historical testing. For the initial owner, create a confirmed Auth user under operator control and insert an active superadmin profile linked to its exact UUID, then assign it in the same database transaction as the profile insert. Never reuse a seed login. Resolve any existing unlinked profile's identity mapping before an upgrade.

PG Updated is already initialized and its selected owner is configured. The fresh-install procedure above must not be rerun against it.

## Access loss and rollback

Verify the owner's identity and authority using the client's offline handover contacts. A trusted Auth operator can restore access to that exact UUID, revoke sessions and arrange private credential delivery. Verify a fresh sign-in and the original profile linkage and record who authorized and performed recovery. Do not create a replacement owner or change the owner UUID as a password-recovery shortcut.

Database owners, cloud-console operators and holders of Auth administration secrets sit inside the infrastructure trust boundary. They can change passwords, privileges or schema outside application controls. Restrict and audit those credentials.

If rollout fails, keep management traffic closed. Prefer a forward repair with the guard and owner row in place. Restoring only an old Edge Function reopens the Auth takeover path even if the database guard remains. If the whole release must be reversed, restore the matching backup, functions and client in maintenance, reconcile later writes separately, and keep vulnerable management endpoints inaccessible.

## Regression checks

From the application root, run the locked pnpm install, pnpm typecheck and pnpm build. Run node scripts/test-owner-functions.mjs for the Edge handler tests with a fictional service adapter. For the isolated PostgreSQL tests, supply the file URL of the installed PGlite 0.6.1 module to node scripts/test-owner-db.mjs, once without flags and once with --upgrade. The browser check takes the Playwright Core module URL as its first argument and uses an installed Edge browser and a fixture build configured with http://localhost:54321 and a public test key. It intercepts every network request.

The separate scripts/test-owner-local.mjs integration check uses the actual local Auth, REST and deployed Edge services. It requires an empty disposable Auth store, all migrations applied, all three functions served, psql on PATH, and local credentials in PG_TEST_DATABASE_URL, PG_TEST_ANON_KEY and PG_TEST_SERVICE_KEY. Set PG_TEST_DISPOSABLE=yes. The script accepts only loopback ports 54321 and 54322 and leaves its fictional accounts in that disposable installation. Run it before any customer deployment.
