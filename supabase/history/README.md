# Historical schema sources

The original 18 production migration files are retained unchanged in `original-migrations/` for provenance and historical-upgrade regression tests. They are outside the active migration directory and must not be applied individually to PG Updated.

A new empty PG Updated database starts from the single `*_pg_updated_baseline.sql` file in `supabase/migrations`. Its version must match the server-recorded baseline version. Subsequent changes are new migrations in that active directory.

The baseline preserves the original ordered SQL. `source-manifest.json` records each archived file hash. Clean-schema tests execute the active baseline; historical-upgrade tests execute these original files with the explicitly disposable demo fixtures, followed by any active post-baseline migrations. No historical demo records are included in the production baseline.
