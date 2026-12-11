# Run the separate updated PG project on Windows

This is the new `PG_Updated_New` application folder. Keep the older website and its backend intact. The supplied Supabase project `egedgyagfqdamzconjek` belongs to the older website; it is not the intended backend for this updated copy.

## Current setup status

The new **PG Updated** Supabase project has been created at `https://komfsxinvkavtnutvbqd.supabase.co`. The separately supplied private ZIP includes configured `.env.local` settings. Git clones exclude that file: copy `.env.local` from your working updated PG folder, or copy `.env.example` and fill the new project's public key. Do not use the older website's `.env.local` or credentials.

The database schema and all five Edge Functions are installed. Public data access and authentication rejection checks passed. The selected owner's confirmed Auth account is now linked to an active super-admin profile and the single installation-owner record; database verification passed on 11 December 2026. Buildings, residents and payments remain empty. Property setup and hosted Auth/recovery settings remain; see `RECOVERY-VALIDATION.md`. Authenticated frontend sign-in has not yet been tested, and the frontend has not been published to Vercel.

| Item | Updated project |
| --- | --- |
| Folder | `PG_Updated_New` |
| Application name | `pg-hostel-management-updated` |
| Windows launcher | `START-UPDATED-PG.cmd` |
| Local development address | `http://127.0.0.1:5174` |
| Production-build preview port | `4174` |
| New Supabase project | `PG Updated` |
| New Supabase project URL | `https://komfsxinvkavtnutvbqd.supabase.co` |
| Frontend public settings | Configured in the private ZIP; create local settings after cloning Git |

## Repair Smart Allocation after updating

If you saw **Failed to fetch dynamically imported module** when opening Smart Allocation, follow [SMART-ALLOCATION-FIX.md](SMART-ALLOCATION-FIX.md). It covers both a fresh extraction of the complete updated ZIP and the four-file patch option. Preserve the existing updated project's `.env.local`.

Stop the existing server with **Ctrl+C**, apply the update, then run `REFRESH-UPDATED-PG.cmd` once. Keep its terminal open, press **Ctrl+Shift+R** in the browser, and open **Admin Login > Smart Allocation**. Later starts can use `START-UPDATED-PG.cmd` as usual. This repair needs no database or owner-account setup changes.

## Start on your laptop

1. Clone the complete repository into its own folder, or extract the whole updated ZIP into a folder such as `Documents\PG_Updated_New`. Keep it separate from the older website. The small repair patch alone is not a runnable project; the complete root includes `package.json`, `pnpm-lock.yaml`, `index.html`, `src`, `scripts`, and `supabase`.
2. Install Node.js 22 or 24 with npm if it is not already installed.
3. Keep the private ZIP's supplied `.env.local`, or copy that file from your working updated project after cloning Git. To configure a clone from scratch, copy `.env.example` to `.env.local` and fill the new project's public key. The URL must target `komfsxinvkavtnutvbqd.supabase.co`. Secret/service-role keys and database passwords do not belong in this browser application. Local environment files stay outside Git.
4. Double-click `START-UPDATED-PG.cmd`. It opens this folder in VS Code when the `code` command is available, checks the local settings, installs the versions recorded in the lockfile and opens the new app at `http://127.0.0.1:5174`.
5. Keep the terminal window open while using the application. Press **Ctrl+C** in that window to stop it.

Open **Admin Login** at `/admin/login` with the selected owner's email and the password you chose privately. Owner setup was verified in the database; this frontend sign-in is the next user check.

The first dependency installation requires an internet connection. If port 5174 is occupied, the launcher stops instead of silently choosing another port. The older website can retain its own folder, backend settings and development port.

Use a fresh terminal without `VITE_SUPABASE_URL` or `VITE_SUPABASE_ANON_KEY` overrides inherited from the old project. Environment variables set in the shell can take precedence over `.env.local`.

If settings are absent or invalid, the launcher opens `.env.local` for configuration. That check validates the settings' format; it does not establish that the database or login accounts are ready.

## Use the VS Code terminal

Open **this updated folder** in VS Code, select **Terminal > New Terminal** and run:

```powershell
npx.cmd --yes pnpm@10.30.3 install --frozen-lockfile
npx.cmd --yes pnpm@10.30.3 dev --host 127.0.0.1 --port 5174 --strictPort --open
```

The `npx.cmd` spelling avoids a PowerShell execution-policy error from an `npx.ps1` wrapper. No global pnpm installation or system policy change is needed.

To create and inspect a production build locally:

```powershell
npx.cmd --yes pnpm@10.30.3 build
npx.cmd --yes pnpm@10.30.3 preview --host 127.0.0.1 --port 4174 --strictPort
```

## Included source and behavior

- Complete React, TypeScript and Vite frontend.
- Supabase migrations and Edge Function source from the recovered 6 December release.
- Restored **Smart Allocation** navigation, use of one recommendation for baseline comparison, saved audit IDs and explicit persistence/history feedback.
- Smart Allocation loads with the other admin routes and has a route error screen with reload and dashboard actions. An optional refresh launcher rebuilds the local Vite dependency cache.
- A Windows launcher and a settings checker that does not print the public key.

Smart Allocation is advisory: it ranks options and can save recommendation history when the configured backend permits it. Its bed-allocation action remains disabled. Current admission, authentication and room-management source is preserved.

For hosted Supabase there is no separate Node/Express or Spring API server to start. The new Supabase project needs the matching schema, Auth setup and deployed functions before the corresponding workflows can operate. Starting Vite only starts the frontend.

## Source provenance and release preparation

The source was recovered on 10 December 2026 from `Charan-teja49/pg_website-application-`, commit `879fd3a1db0590065bf935fc8acf08766bf4df17` from 6 December. The earlier saved frontend fixes were restored from `PG-staging-repair-and-QA.zip`; the old standalone SQL policy repairs were not applied.

This is a reconstructed complete source package, not a byte-for-byte copy of an earlier temporary demo. Dependencies are installed on the Windows machine; `node_modules`, Git metadata and build output are excluded from the download.

Use `docs/client-release.md` to prepare the separate new backend. Use `VERCEL_DEPLOY.md` for a later, distinct Vercel project. Historical README credentials are not verified accounts for this project. See `RECOVERY-VALIDATION.md` for the checks actually completed during packaging.
