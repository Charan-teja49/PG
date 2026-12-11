-- Pin helper name resolution without changing caller authorization or public views.
alter function hostel_private.guard_bed() set search_path = '';
alter function public.set_updated_at() set search_path = '';
-- These legacy helpers use unqualified public objects. Put temporary objects last.
alter function public.recompute_unit_occupancy(bigint) set search_path = public, pg_temp;
alter function public.app_admin_can_student(uuid,bigint) set search_path = public, pg_temp;

-- Existing trigger attachments continue to run. Direct application execution is unnecessary.
-- recompute_unit_occupancy is called by the owner-executed bed trigger.
revoke execute on function
  public.trg_bed_after_change(),
  public.set_updated_at(),
  public.recompute_unit_occupancy(bigint),
  hostel_private.guard_bed()
from public, anon, authenticated;

-- Keep authenticated access to the guarded app_* RLS helpers, record_rent and
-- place_resident. Keep the intentionally limited anonymous availability/price views.
