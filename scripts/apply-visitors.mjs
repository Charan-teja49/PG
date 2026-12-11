// Historical standalone visitor setup is intentionally disabled for PG Updated.
// The active initial baseline creates this table and its final authorization rules.
console.error('PG Updated uses the complete schema in supabase/migrations.');
console.error('Do not apply the archived visitor migration separately.');
console.error('Use the new project setup and migration procedure in docs/client-release.md.');
process.exitCode = 1;
