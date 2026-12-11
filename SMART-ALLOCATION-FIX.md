# Repair Smart Allocation loading

This update addresses the separate route import shown in the error **Failed to fetch dynamically imported module**, which named `IntelligentPGModule.tsx`. Smart Allocation now loads with the other admin routes. Its route error screen also offers **Reload page** and **Back to dashboard**.

The exact Windows failure has not been reproduced. The original module returned HTTP 200 in a clean local development check; that does not establish why the laptop request failed. See [RECOVERY-VALIDATION.md](RECOVERY-VALIDATION.md) for verification limits.

## Apply the update

First, press **Ctrl+C** in the terminal running PG to stop the existing server. Then choose one update method:

| Download | What to do |
| --- | --- |
| Complete updated project ZIP | Extract the entire ZIP into a new, separate folder, such as `Documents\PG_Updated_New_Fixed`. Run the files from that extracted folder. Preserve your current updated PG project's `.env.local` by copying it into the new folder. |
| Four-file repair patch | Copy the four files below into your existing updated PG project, keeping their relative paths. Replace existing files when prompted and add the two new files. Keep your current `.env.local`. |

The four patch files are:

1. `src/app/routes.tsx` — replace.
2. `src/app/components/SmartAllocationErrorBoundary.tsx` — add.
3. `START-UPDATED-PG.cmd` — replace.
4. `REFRESH-UPDATED-PG.cmd` — add.

Use the settings from your **updated PG project** when preserving `.env.local`. This repair requires no changes to Supabase data, keys or the selected owner account. Do not repeat the owner bootstrap.

## Restart and check

1. Double-click `REFRESH-UPDATED-PG.cmd` in the updated folder. Its prompt reminds you to stop the old server; press a key to continue after doing so.
2. Let the dependency installation finish. The launcher starts PG at `http://127.0.0.1:5174` with a fresh Vite dependency cache. Keep the terminal window open.
3. In the browser, press **Ctrl+Shift+R** once to reload the page fully.
4. Open **Admin Login** at `http://127.0.0.1:5174/admin/login`, sign in with your existing owner account if needed, and select **Smart Allocation**.

Use `START-UPDATED-PG.cmd` for later starts. The refresh launcher is an optional recovery step. If the launcher says port 5174 is already in use, stop the existing PG server before trying again.

## If it still fails

Copy the **first red error in the Vite terminal**, including its file path and message. If the terminal shows no error, open the browser's developer tools, select **Network**, reload, and capture the failed request's URL, HTTP status and response text. Share those diagnostics without passwords, authorization headers or tokens.

The generic module-fetch screenshot alone does not distinguish a stopped server, a failed transform or stale dependency files. The Windows launchers and authenticated Smart Allocation workflow have not been tested on your laptop.
