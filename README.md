# PG Updated

A separate updated PG/hostel management project with its own Supabase backend.

This repository contains the complete application, including the Smart Allocation loading repair, dependencies and lockfile, Supabase migrations, Edge Functions, and Windows launchers.

## Run on Windows

1. Clone the complete repository into a new folder:

   ```cmd
   git clone https://github.com/Charan-teja49/PG.git PG-Complete
   cd PG-Complete
   ```

2. Use Node.js 22 or 24 with npm.
3. Copy `.env.local` from your existing working **PG Updated** folder. Alternatively, copy `.env.example` to `.env.local` and fill `VITE_SUPABASE_ANON_KEY` with the **new PG Updated project's public publishable or legacy anon key**. The template already contains the new project URL. Use a public client key, never a secret/service-role key or database password.
4. Double-click **START-UPDATED-PG.cmd**.
5. Open **http://127.0.0.1:5174** if the browser does not open automatically.

The launcher opens this folder in VS Code when the `code` command is available. Leave its terminal window open while using the app. Local environment files, installed dependencies, and build output are excluded from Git. The private project ZIP supplied separately includes configured public frontend settings; Git clones require the local settings step above.

For the earlier Smart Allocation loading error, stop the existing server and run **REFRESH-UPDATED-PG.cmd** once, then press **Ctrl+Shift+R** in the browser. See [Smart Allocation repair](SMART-ALLOCATION-FIX.md).

## Backend

- Name: **PG Updated**
- Project reference: `komfsxinvkavtnutvbqd`
- API URL: `https://komfsxinvkavtnutvbqd.supabase.co`
- Region: Mumbai (`ap-south-1`)
- Schema and five application Edge Functions: installed
- Selected owner account: configured; database linkage verified on 11 December 2026
- Property catalogue and hosted Auth settings: still to be configured

The old website's project `egedgyagfqdamzconjek` is separate. This project does not copy its users or records. There are no seeded demo login credentials.

After starting the app, open `/admin/login` and use the selected owner's email and the password you chose privately. Authenticated frontend sign-in has not yet been tested. Buildings, residents and payments remain empty.

## Guides

- [Windows startup](START-HERE.md)
- [Completed checks and remaining setup](RECOVERY-VALIDATION.md)
- [Backend setup and owner bootstrap](docs/client-release.md)
- [Separate frontend deployment](VERCEL_DEPLOY.md)
- [Historical migration sources](supabase/history/README.md)

The code is based on source commit `879fd3a1db0590065bf935fc8acf08766bf4df17` and includes the recovered Smart Allocation interface fixes. This separate repository is `Charan-teja49/PG`. The old source repository and old website remain separate. Publishing source to GitHub does not deploy the frontend or replay the database migrations.
