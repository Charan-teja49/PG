# Deploy the separate updated PG website to Vercel

For a Git clone, create `.env.local` from `.env.example` and configure the new project's public key, or copy the settings from the separately supplied updated-project ZIP. Local environment files are deliberately excluded from this repository. Configure the same public frontend settings in Vercel when deploying.

This guide is for `PG_Updated_New` and a **new Vercel project**. Preserve the older website's repository, deployment, domain and Supabase backend. The frontend has not been published to Vercel; the separate Supabase backend and Edge Functions are already installed.

## Complete the new backend setup first

The supplied Supabase project `egedgyagfqdamzconjek` remains the older website's backend. A separate **PG Updated** project has now been created at `https://komfsxinvkavtnutvbqd.supabase.co`, and its public frontend settings are configured in this folder's `.env.local`.

The database schema and all five Edge Functions are installed on the new backend. The selected owner is configured, with confirmed Auth and matching active super-admin/installation-owner linkage verified in the database on 11 December 2026. Authenticated frontend sign-in has not yet been tested. Before publishing the frontend, configure the property catalogue and finish the hosted Auth settings in `docs/client-release.md`. See `RECOVERY-VALIDATION.md` for exact verification and remaining setup.

Follow `docs/client-release.md` for the new backend setup and verification. Do not copy old project credentials into the new deployment or run this project's migrations against the old backend. Starting the frontend or setting its URL/key does not initialize its database.

## Create a distinct Vercel project when deployment is requested

1. Put this updated source in its own repository or an explicitly selected separate project directory. The recovered source's original repository is provenance, not an instruction to overwrite the old website.
2. In Vercel choose **Add New > Project** and select that updated source. Use a distinct project name such as `pg-hostel-management-updated`.
3. Set the root directory to the folder containing this copy's `package.json`.
4. Configure the build:

   | Setting | Value |
   | --- | --- |
   | Framework | Vite |
   | Node.js | A supported project runtime: 22 or 24 |
   | Install command | `pnpm install --frozen-lockfile` |
   | Build command | `pnpm build` |
   | Output directory | `dist` |

   The package records `pnpm@10.30.3` as its package manager. The included `vercel.json` supplies the SPA rewrite for direct navigation and refresh.

5. Set the new project's frontend environment variables for the intended deployment environment:

   | Variable | Value |
   | --- | --- |
   | `VITE_SUPABASE_URL` | `https://komfsxinvkavtnutvbqd.supabase.co` |
   | `VITE_SUPABASE_ANON_KEY` | The new project's public key already configured in this copy's `.env.local` |
   | `VITE_RETAIN_DOCUMENTS` | `no`, unless document retention is deliberately configured on both sides |
   | `VITE_SMS_RECOVERY` | `no`, unless an approved SMS recovery setup is configured on both sides |

   Copy only the public frontend values from the supplied new-project `.env.local` into the matching Vercel settings. Do not upload `.env.local` to Git. Anything prefixed `VITE_` is bundled into browser code, so secret/service-role keys and database passwords must remain outside these variables.

6. Deploy the new project when ready, then use its assigned Vercel URL. Keep the old website's domain attached to the old deployment.

## Configure authentication for the new URL

In the **new Supabase project**, set the appropriate Site URL and explicit redirect allowlist for the new website. Add the local updated-app origin `http://127.0.0.1:5174` only where required for local development. Configure recovery behavior according to `docs/client-release.md`.

Use accounts created for the new backend. Historical demo usernames and passwords from earlier documentation are not verified for this project, and the old backend's users are not automatically copied.

## Verify the new deployment

Check the public page, admin and student sign-in pages, direct links and refreshes. With authorized test accounts on the new backend, verify resident admission, room allocation, manual fee recording, receipts, complaints, visitors and Smart Allocation history. Record only fictional test data during setup.

Verify that requests go to the new Supabase host and that the older website continues using its original backend. A successful frontend build alone does not establish backend readiness.

For local launch instructions and the separate development/preview ports, see `START-HERE.md`. Use `RECOVERY-VALIDATION.md` for the validation record rather than treating the deployment steps above as completed work.
