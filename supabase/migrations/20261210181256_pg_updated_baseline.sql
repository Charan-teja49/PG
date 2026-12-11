-- PG Updated: initial schema for a new, empty Supabase project.
-- Source: the 18 production migrations archived under supabase/history/original-migrations.
-- The migration runner owns the transaction. No embedded BEGIN/COMMIT statements.
-- Do not apply individual archived migrations to this baseline-managed project.

-- BEGIN ORIGINAL MIGRATION: 0001_init.sql
-- PG — Hostel Management
-- Migration 0001: initial multi-building schema
--
-- Run this once in Supabase Dashboard → SQL Editor → New query.
-- Idempotent? No. Run once on a fresh project.

-- ============================================================
-- ENUMS
-- ============================================================
create type building_code as enum (
  'chalapathi-main', 'stanza', 'villas', 'siddha-middle'
);

create type unit_type as enum (
  'floor', 'flat', 'room', 'villa', 'other'
);

create type vacancy_status as enum (
  'Available', 'Partially Occupied', 'Occupied'
);

create type payment_plan as enum ('Yearly', 'Semester');

create type payment_status as enum (
  'Pending', 'Partially Paid', 'Fully Paid'
);

create type payment_mode as enum ('Online', 'Cash');

create type payment_method as enum (
  'PhonePe', 'Google Pay', 'Paytm', 'Bank Transfer', 'Other'
);

create type complaint_category as enum (
  'Electricity', 'Plumbing', 'AC', 'WiFi', 'Cleaning', 'Others'
);

create type complaint_status as enum ('Unsolved', 'In Progress', 'Solved');

create type room_change_status as enum ('Pending', 'Approved', 'Rejected');

create type student_status as enum ('active', 'inactive');

create type admin_role as enum ('super', 'building_staff');

-- ============================================================
-- BUILDINGS
-- ============================================================
create table buildings (
  id                  bigserial primary key,
  code                building_code unique not null,
  name                text not null,
  short_name          text not null,
  yearly_fee          numeric(10,2) not null,
  electricity_fee     numeric(10,2) not null default 0,
  non_refundable_fee  numeric(10,2) not null default 0,
  planned_capacity    integer not null default 0,
  hierarchy           jsonb not null default '{}'::jsonb,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- ============================================================
-- UNITS  (floors / flats / rooms / villas)
-- Self-referencing parent pointer lets one table model every
-- building's hierarchy regardless of depth.
-- ============================================================
create table units (
  id              bigserial primary key,
  building_id     bigint not null references buildings(id) on delete cascade,
  parent_unit_id  bigint references units(id) on delete cascade,
  type            unit_type not null,
  label           text not null,
  capacity        integer not null default 0,
  occupied_count  integer not null default 0,
  vacancy_status  vacancy_status not null default 'Available',
  notes           text,
  created_at      timestamptz not null default now(),
  unique (building_id, type, label)
);

create index idx_units_building on units(building_id);
create index idx_units_parent on units(parent_unit_id);

-- ============================================================
-- BEDS
-- ============================================================
create table beds (
  id              bigserial primary key,
  unit_id         bigint not null references units(id) on delete cascade,
  label           text not null,
  is_occupied     boolean not null default false,
  student_id      bigint,
  created_at      timestamptz not null default now(),
  unique (unit_id, label)
);

create index idx_beds_unit on beds(unit_id);
create index idx_beds_student on beds(student_id);

-- ============================================================
-- STUDENTS
-- Auth: we mirror Supabase Auth users into this table by
-- setting students.id = auth.users.id (uuid) when a row is
-- created via the `register_student` RPC. Until then we just
-- use a bigserial id and store the supabase auth user uuid
-- in `auth_user_id`.
-- ============================================================
create table students (
  id                bigserial primary key,
  auth_user_id      uuid unique,                          -- references auth.users(id)
  mobile            text unique not null,
  name              text not null,
  building_id       bigint references buildings(id) on delete set null,
  bed_id            bigint references beds(id) on delete set null,
  course            text,
  college_id        text unique,
  parent_mobile     text,
  branch            text,
  aadhaar_number    text unique,
  aadhaar_image_url text,
  notes             text,
  status            student_status not null default 'active',
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create index idx_students_building on students(building_id);
create index idx_students_mobile on students(mobile);

-- forward-add the FK from beds back to students
alter table beds
  add constraint fk_beds_student
  foreign key (student_id) references students(id) on delete set null;

-- ============================================================
-- FEE STRUCTURES (one row per student)
-- ============================================================
create table fee_structures (
  id                  bigserial primary key,
  student_id          bigint unique not null references students(id) on delete cascade,
  payment_plan        payment_plan not null default 'Yearly',
  yearly_fee          numeric(10,2) not null,
  electricity_fee     numeric(10,2) not null default 0,
  non_refundable_fee  numeric(10,2) not null default 0,
  total_payable       numeric(10,2) not null,
  total_paid          numeric(10,2) not null default 0,
  balance_amount      numeric(10,2) not null,
  payment_status      payment_status not null default 'Pending',
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- ============================================================
-- PAYMENTS
-- ============================================================
create table payments (
  id                bigserial primary key,
  student_id        bigint not null references students(id) on delete cascade,
  amount            numeric(10,2) not null check (amount > 0),
  payment_mode      payment_mode not null,
  payment_method    payment_method,
  payment_date      date not null,
  received_by       text not null,
  transaction_notes text,
  created_at        timestamptz not null default now()
);

create index idx_payments_student on payments(student_id);
create index idx_payments_date on payments(payment_date);

-- ============================================================
-- COMPLAINTS
-- ============================================================
create table complaints (
  id           bigserial primary key,
  student_id   bigint not null references students(id) on delete cascade,
  building_id  bigint references buildings(id) on delete set null,
  category     complaint_category not null,
  description  text not null,
  status       complaint_status not null default 'Unsolved',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index idx_complaints_building on complaints(building_id);
create index idx_complaints_status on complaints(status);

-- ============================================================
-- ROOM CHANGE REQUESTS
-- ============================================================
create table room_change_requests (
  id                bigserial primary key,
  student_id        bigint not null references students(id) on delete cascade,
  current_bed_id    bigint references beds(id) on delete set null,
  requested_unit_id bigint references units(id) on delete set null,
  reason            text not null,
  status            room_change_status not null default 'Pending',
  created_at        timestamptz not null default now()
);

-- ============================================================
-- ANNOUNCEMENTS  (building_id null => global)
-- ============================================================
create table announcements (
  id           bigserial primary key,
  building_id  bigint references buildings(id) on delete cascade,
  title        text not null,
  message      text not null,
  created_at   timestamptz not null default now()
);

create index idx_announcements_building on announcements(building_id);

-- ============================================================
-- FOOD MENU
-- ============================================================
create table food_menu (
  id           bigserial primary key,
  building_id  bigint references buildings(id) on delete cascade,
  day_of_week  text not null,
  meal_type    text not null check (meal_type in ('Breakfast','Lunch','Dinner')),
  items        text not null,
  unique (building_id, day_of_week, meal_type)
);

-- ============================================================
-- MAINTENANCE
-- ============================================================
create table maintenance (
  id            bigserial primary key,
  building_id   bigint references buildings(id) on delete set null,
  description   text not null,
  cost          numeric(10,2) not null,
  performed_on  date not null,
  notes         text,
  created_at    timestamptz not null default now()
);

create index idx_maintenance_building on maintenance(building_id);

-- ============================================================
-- ADMINS / STAFF
-- super_admin: role='super', assigned_building_id null
-- building staff: role='building_staff', assigned_building_id set
-- ============================================================
create table admins (
  id                    bigserial primary key,
  auth_user_id          uuid unique,
  mobile                text unique,
  username              text unique not null,
  name                  text,
  role                  admin_role not null default 'building_staff',
  assigned_building_id  bigint references buildings(id) on delete set null,
  is_active             boolean not null default true,
  created_at            timestamptz not null default now()
);

create index idx_admins_building on admins(assigned_building_id);

-- ============================================================
-- TRIGGERS — keep updated_at fresh
-- ============================================================
create or replace function set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end
$$;

create trigger trg_buildings_updated      before update on buildings      for each row execute function set_updated_at();
create trigger trg_students_updated       before update on students       for each row execute function set_updated_at();
create trigger trg_fee_structures_updated before update on fee_structures for each row execute function set_updated_at();
create trigger trg_complaints_updated     before update on complaints     for each row execute function set_updated_at();

-- ============================================================
-- HELPERS — recompute occupancy after a bed assignment change
-- ============================================================
create or replace function recompute_unit_occupancy(p_unit_id bigint)
returns void language plpgsql as $$
declare
  v_capacity   integer;
  v_occupied   integer;
  v_status     vacancy_status;
begin
  select count(*) into v_capacity from beds where unit_id = p_unit_id;
  select count(*) into v_occupied from beds where unit_id = p_unit_id and is_occupied;

  if v_occupied = 0 then
    v_status := 'Available';
  elsif v_occupied < v_capacity then
    v_status := 'Partially Occupied';
  else
    v_status := 'Occupied';
  end if;

  update units
     set capacity       = v_capacity,
         occupied_count = v_occupied,
         vacancy_status = v_status
   where id = p_unit_id;
end
$$;

create or replace function trg_bed_after_change()
returns trigger language plpgsql as $$
begin
  perform recompute_unit_occupancy(coalesce(new.unit_id, old.unit_id));
  return null;
end
$$;

create trigger trg_beds_recompute
after insert or update or delete on beds
for each row execute function trg_bed_after_change();

-- ============================================================
-- RLS — disabled for now; enable + add policies in 0003 once
-- the auth flow is wired and tested end-to-end.
-- ============================================================
-- alter table buildings           enable row level security;
-- alter table units               enable row level security;
-- alter table beds                enable row level security;
-- alter table students            enable row level security;
-- alter table fee_structures      enable row level security;
-- alter table payments            enable row level security;
-- alter table complaints          enable row level security;
-- alter table room_change_requests enable row level security;
-- alter table announcements       enable row level security;
-- alter table food_menu           enable row level security;
-- alter table maintenance         enable row level security;
-- alter table admins              enable row level security;
-- END ORIGINAL MIGRATION: 0001_init.sql

-- BEGIN ORIGINAL MIGRATION: 0002_seed_buildings.sql
-- Reserved historical version. Disposable demo data lives in supabase/demo/.
-- END ORIGINAL MIGRATION: 0002_seed_buildings.sql

-- BEGIN ORIGINAL MIGRATION: 0003_rls.sql
-- PG — Hostel Management
-- Migration 0003: enable Row-Level Security with permissive policies for v1.
--
-- Strategy
--   • Tables with non-sensitive operational info (buildings, units, beds,
--     announcements, food_menu) are readable by anyone — including anon —
--     so the public landing page (PublicRoomView) and pre-login screens work.
--   • Sensitive tables (admins, students, fee_structures, payments,
--     complaints, room_change_requests, maintenance) require an authenticated
--     session.
--   • Any authenticated user can write any table for now. We'll tighten this
--     in 0004_rls_strict.sql once admin / building_staff / student logic is
--     fully wired and tested.
--
-- Run AFTER 0001_init and 0002_seed.

-- ============================================================
-- Enable RLS
-- ============================================================
alter table buildings           enable row level security;
alter table units               enable row level security;
alter table beds                enable row level security;
alter table students            enable row level security;
alter table fee_structures      enable row level security;
alter table payments            enable row level security;
alter table complaints          enable row level security;
alter table room_change_requests enable row level security;
alter table announcements       enable row level security;
alter table food_menu           enable row level security;
alter table maintenance         enable row level security;
alter table admins              enable row level security;

-- ============================================================
-- Public read tables (anon + authenticated)
-- ============================================================
create policy "buildings_read_public"     on buildings     for select using (true);
create policy "units_read_public"         on units         for select using (true);
create policy "beds_read_public"          on beds          for select using (true);
create policy "announcements_read_public" on announcements for select using (true);
create policy "food_menu_read_public"     on food_menu     for select using (true);

-- ============================================================
-- Sensitive read (authenticated only)
-- ============================================================
create policy "admins_read_auth"             on admins             for select to authenticated using (true);
create policy "students_read_auth"           on students           for select to authenticated using (true);
create policy "fee_structures_read_auth"     on fee_structures     for select to authenticated using (true);
create policy "payments_read_auth"           on payments           for select to authenticated using (true);
create policy "complaints_read_auth"         on complaints         for select to authenticated using (true);
create policy "rcr_read_auth"                on room_change_requests for select to authenticated using (true);
create policy "maintenance_read_auth"        on maintenance        for select to authenticated using (true);

-- ============================================================
-- Writes (authenticated only) — one combined policy per table.
-- 'for all' here covers insert/update/delete. SELECT keeps using
-- the read policies above; for sensitive tables, only the
-- authenticated read policy applies.
-- ============================================================
create policy "buildings_write_auth"         on buildings           for all to authenticated using (true) with check (true);
create policy "units_write_auth"             on units               for all to authenticated using (true) with check (true);
create policy "beds_write_auth"              on beds                for all to authenticated using (true) with check (true);
create policy "admins_write_auth"            on admins              for all to authenticated using (true) with check (true);
create policy "students_write_auth"          on students            for all to authenticated using (true) with check (true);
create policy "fee_structures_write_auth"    on fee_structures      for all to authenticated using (true) with check (true);
create policy "payments_write_auth"          on payments            for all to authenticated using (true) with check (true);
create policy "complaints_write_auth"        on complaints          for all to authenticated using (true) with check (true);
create policy "rcr_write_auth"               on room_change_requests for all to authenticated using (true) with check (true);
create policy "announcements_write_auth"     on announcements       for all to authenticated using (true) with check (true);
create policy "food_menu_write_auth"         on food_menu           for all to authenticated using (true) with check (true);
create policy "maintenance_write_auth"       on maintenance         for all to authenticated using (true) with check (true);
-- END ORIGINAL MIGRATION: 0003_rls.sql

-- BEGIN ORIGINAL MIGRATION: 0004_test_data.sql
-- Reserved historical version. Disposable demo data lives in supabase/demo/.
-- END ORIGINAL MIGRATION: 0004_test_data.sql

-- BEGIN ORIGINAL MIGRATION: 0005_visitor_log.sql
-- PG — Hostel Management
-- Migration 0005: visitor log table.
--
-- Tracks people who entered / exited the PG to visit a student.
-- Designed as an append-only log: `entered_at` is set on insert,
-- `exited_at` is updated when the visitor leaves (NULL while still inside).
--
-- Paste this whole file into the Supabase SQL Editor and run.

create table visitors (
  id              bigserial primary key,
  building_id     bigint not null references buildings(id) on delete cascade,
  student_id      bigint references students(id) on delete set null,
  visitor_name    text not null,
  visitor_mobile  text,
  relation        text,                -- "Parent", "Sibling", "Friend"…
  purpose         text,
  entered_at      timestamptz not null default now(),
  exited_at       timestamptz,
  id_proof_note   text,                -- "Aadhaar XXXX-1234"
  notes           text,
  created_at      timestamptz not null default now()
);
create index idx_visitors_building on visitors(building_id);
create index idx_visitors_student  on visitors(student_id);
alter table visitors enable row level security;
create policy "visitors_read_auth"  on visitors for select to authenticated using (true);
create policy "visitors_write_auth" on visitors for all    to authenticated using (true) with check (true);
-- END ORIGINAL MIGRATION: 0005_visitor_log.sql

-- BEGIN ORIGINAL MIGRATION: 0006_student_extras.sql
-- PG — Hostel Management
-- Migration 0006: nice-to-have student fields for future features.
--
-- All columns are nullable so existing rows aren't affected. Each unlocks
-- a feature that ships in a later release:
--   • dob                       → birthday tracker / age check on admission
--   • joining_date              → tenure on dashboard
--   • emergency_contact_name    → in-room sign / emergency call sheet
--   • emergency_contact_relation
--   • emergency_contact_mobile  → distinct from parent_mobile
--   • is_veg                    → mess preference, food-menu hint
--   • dietary_notes             → allergies, special needs
--
-- Run once in SQL Editor. Idempotent — `if not exists` guards on each.

alter table students
  add column if not exists dob date,
  add column if not exists joining_date date,
  add column if not exists emergency_contact_name text,
  add column if not exists emergency_contact_relation text,
  add column if not exists emergency_contact_mobile text,
  add column if not exists is_veg boolean,
  add column if not exists dietary_notes text;

-- Optional index for birthday queries
create index if not exists idx_students_dob_month on students ((extract(month from dob)));
-- END ORIGINAL MIGRATION: 0006_student_extras.sql

-- BEGIN ORIGINAL MIGRATION: 0007_storage_policies.sql
-- PG — Hostel Management
-- Migration 0007: storage policies for the `aadhaar` bucket.
--
-- The bucket itself is already created by the admin (`scripts/setup-storage.mjs`)
-- with public=true. Reads are open, but writes/updates/deletes need policies.
--
-- Run ONCE in Supabase SQL Editor.

create policy "aadhaar_select_public"
  on storage.objects for select
  to public
  using (bucket_id = 'aadhaar');

create policy "aadhaar_insert_auth"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'aadhaar');

create policy "aadhaar_update_auth"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'aadhaar')
  with check (bucket_id = 'aadhaar');

create policy "aadhaar_delete_auth"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'aadhaar');
-- END ORIGINAL MIGRATION: 0007_storage_policies.sql

-- BEGIN ORIGINAL MIGRATION: 0008_visitor_requests.sql
-- PG — Hostel Management
-- Migration 0008: visitor flow becomes request → approval, not direct walk-in logging.
--
-- New columns:
--   status              'Pending' | 'Approved' | 'Rejected' (default Pending)
--   requested_arrival   timestamptz (when student expects the visitor)
--   decision_note       text (admin's reason for approve/reject)
--
-- `entered_at` is no longer auto-set on insert — admin marks the entry once
-- the visitor actually arrives. Walk-ins logged directly by admin still work
-- (the admin's "Log walk-in" button sets status='Approved' + entered_at=now()
-- in a single INSERT).
--
-- Run AFTER 0005_visitor_log.sql.

-- 1. Allow entered_at to be NULL while the visit is still a request.
alter table visitors alter column entered_at drop default;
alter table visitors alter column entered_at drop not null;

-- 2. New columns
alter table visitors
  add column if not exists status text not null default 'Pending'
    check (status in ('Pending', 'Approved', 'Rejected'));
alter table visitors
  add column if not exists requested_arrival timestamptz;
alter table visitors
  add column if not exists decision_note text;

-- 3. Back-fill: any existing rows with entered_at set were walk-ins; mark them Approved.
update visitors
   set status = 'Approved'
 where entered_at is not null
   and status = 'Pending';
-- END ORIGINAL MIGRATION: 0008_visitor_requests.sql

-- BEGIN ORIGINAL MIGRATION: 0009_intelligent_module_schema.sql
-- PG — Hostel Management
-- Migration 0009: Add-On Schema for Context-Aware Dynamic PG Accommodation Optimization System
--
-- Safe, additive, non-destructive migration.
-- Preserves existing tables, triggers, functions, and RLS policies.

-- ============================================================
-- 1. STUDENT PREFERENCE ATTRIBUTES
-- ============================================================
ALTER TABLE students
  ADD COLUMN IF NOT EXISTS sleep_schedule text DEFAULT 'Flexible',
  ADD COLUMN IF NOT EXISTS study_habit text DEFAULT 'Flexible';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_students_sleep_schedule'
  ) THEN
    ALTER TABLE students ADD CONSTRAINT chk_students_sleep_schedule
      CHECK (sleep_schedule IN ('Early', 'Late', 'Flexible'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_students_study_habit'
  ) THEN
    ALTER TABLE students ADD CONSTRAINT chk_students_study_habit
      CHECK (study_habit IN ('Quiet', 'Group', 'Flexible'));
  END IF;
END $$;

-- ============================================================
-- 2. COMPLAINT ROOM ASSOCIATION
-- ============================================================
ALTER TABLE complaints
  ADD COLUMN IF NOT EXISTS unit_id bigint REFERENCES units(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_complaints_unit ON complaints(unit_id);
CREATE INDEX IF NOT EXISTS idx_complaints_unit_status ON complaints(unit_id, status);

-- ============================================================
-- 3. ALGORITHM CONFIGURATIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS algorithm_configurations (
  id                  bigserial PRIMARY KEY,
  version_label       text UNIQUE NOT NULL,
  is_active           boolean NOT NULL DEFAULT false,
  health_weight       numeric(4,3) NOT NULL DEFAULT 0.350,
  affinity_weight     numeric(4,3) NOT NULL DEFAULT 0.450,
  capacity_weight     numeric(4,3) NOT NULL DEFAULT 0.200,
  decay_lambda        numeric(5,4) NOT NULL DEFAULT 0.0500,
  category_weights    jsonb NOT NULL DEFAULT '{"Electricity": 0.25, "Plumbing": 0.30, "AC": 0.20, "WiFi": 0.10, "Cleaning": 0.15, "Others": 0.10}'::jsonb,
  min_health_threshold numeric(4,3) NOT NULL DEFAULT 0.200,
  created_at          timestamptz NOT NULL DEFAULT now(),
  created_by          uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT chk_algo_weights_non_negative CHECK (
    health_weight >= 0 AND affinity_weight >= 0 AND capacity_weight >= 0
  ),
  CONSTRAINT chk_algo_weights_sum CHECK (
    ABS((health_weight + affinity_weight + capacity_weight) - 1.0) < 0.001
  )
);

CREATE INDEX IF NOT EXISTS idx_algo_config_active ON algorithm_configurations(is_active) WHERE is_active = true;

-- Seed initial configuration (rerun-safe)
INSERT INTO algorithm_configurations (
  version_label,
  is_active,
  health_weight,
  affinity_weight,
  capacity_weight,
  decay_lambda,
  category_weights,
  min_health_threshold
)
VALUES (
  'v1.0-default',
  true,
  0.350,
  0.450,
  0.200,
  0.0500,
  '{"Electricity": 0.25, "Plumbing": 0.30, "AC": 0.20, "WiFi": 0.10, "Cleaning": 0.15, "Others": 0.10}'::jsonb,
  0.200
)
ON CONFLICT (version_label) DO NOTHING;

-- ============================================================
-- 4. SMART ALLOCATION RECOMMENDATIONS (AUDIT LOG)
-- ============================================================
CREATE TABLE IF NOT EXISTS smart_allocation_recommendations (
  id                bigserial PRIMARY KEY,
  student_id        bigint NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  building_id       bigint NOT NULL REFERENCES buildings(id) ON DELETE CASCADE,
  config_id         bigint NOT NULL REFERENCES algorithm_configurations(id) ON DELETE RESTRICT,
  top_score         numeric(5,2) NOT NULL,
  selected_bed_id   bigint REFERENCES beds(id) ON DELETE SET NULL,
  candidates_json   jsonb NOT NULL,
  explanation_json  jsonb,
  status            text NOT NULL DEFAULT 'Suggested' CHECK (status IN ('Suggested', 'Approved', 'Rejected', 'Overridden')),
  decision_note     text,
  decided_by        uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  decided_at        timestamptz
);

CREATE INDEX IF NOT EXISTS idx_smart_rec_student ON smart_allocation_recommendations(student_id);
CREATE INDEX IF NOT EXISTS idx_smart_rec_building ON smart_allocation_recommendations(building_id);

-- ============================================================
-- 5. STUDENT ALLOCATION HISTORY
-- ============================================================
CREATE TABLE IF NOT EXISTS student_allocation_history (
  id              bigserial PRIMARY KEY,
  student_id      bigint NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  bed_id          bigint REFERENCES beds(id) ON DELETE SET NULL,
  unit_id         bigint REFERENCES units(id) ON DELETE SET NULL,
  building_id     bigint REFERENCES buildings(id) ON DELETE SET NULL,
  allocated_at    timestamptz NOT NULL DEFAULT now(),
  released_at     timestamptz,
  allocation_type text NOT NULL DEFAULT 'Manual' CHECK (allocation_type IN ('Manual', 'Smart_Recommended')),
  recommendation_id bigint REFERENCES smart_allocation_recommendations(id) ON DELETE SET NULL,
  release_reason  text,
  created_at      timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_alloc_hist_student ON student_allocation_history(student_id);
CREATE INDEX IF NOT EXISTS idx_alloc_hist_unit ON student_allocation_history(unit_id);
CREATE INDEX IF NOT EXISTS idx_alloc_hist_dates ON student_allocation_history(allocated_at, released_at);

-- ============================================================
-- 6. HISTORICAL BACKFILL (SAFE & CONSERVATIVE)
-- ============================================================

-- Backfill complaints.unit_id for active students currently occupying a bed
UPDATE complaints c
SET unit_id = b.unit_id
FROM students s
JOIN beds b ON s.bed_id = b.id
WHERE c.student_id = s.id
  AND c.unit_id IS NULL
  AND s.bed_id IS NOT NULL;

-- Backfill initial allocation history entries for current bed occupants
INSERT INTO student_allocation_history (student_id, bed_id, unit_id, building_id, allocated_at, allocation_type)
SELECT
  s.id,
  s.bed_id,
  b.unit_id,
  s.building_id,
  s.created_at,
  'Manual'
FROM students s
JOIN beds b ON s.bed_id = b.id
WHERE s.bed_id IS NOT NULL
  AND s.building_id IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM student_allocation_history sah WHERE sah.student_id = s.id AND sah.released_at IS NULL
  );

-- ============================================================
-- 7. ENRICHED ROOM STATE VIEW (READ-ONLY SNAPSHOT)
-- ============================================================
CREATE OR REPLACE VIEW vw_enriched_room_state AS
SELECT
  u.id AS unit_id,
  u.building_id,
  u.label AS unit_label,
  u.type AS unit_type,
  u.capacity,
  u.occupied_count,
  u.vacancy_status,
  b.short_name AS building_short_name,
  COALESCE(comp.active_complaint_count, 0) AS active_complaint_count,
  COALESCE(comp.weighted_penalty_sum, 0.0) AS weighted_penalty_sum
FROM units u
JOIN buildings b ON b.id = u.building_id
LEFT JOIN (
  SELECT
    unit_id,
    COUNT(*) AS active_complaint_count,
    SUM(
      CASE category
        WHEN 'Electricity' THEN 0.25
        WHEN 'Plumbing' THEN 0.30
        WHEN 'AC' THEN 0.20
        WHEN 'WiFi' THEN 0.10
        WHEN 'Cleaning' THEN 0.15
        ELSE 0.10
      END * EXP(-0.05 * (EXTRACT(EPOCH FROM (NOW() - created_at))/86400))
    ) AS weighted_penalty_sum
  FROM complaints
  WHERE status IN ('Unsolved', 'In Progress') AND unit_id IS NOT NULL
  GROUP BY unit_id
) comp ON comp.unit_id = u.id;

-- ============================================================
-- 8. ROW-LEVEL SECURITY (RLS) & HELPER FUNCTIONS
-- ============================================================

CREATE OR REPLACE FUNCTION check_is_admin(p_user_id uuid)
RETURNS boolean LANGUAGE sql SECURITY DEFINER STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM admins
    WHERE auth_user_id = p_user_id AND is_active = true
  );
$$;

CREATE OR REPLACE FUNCTION check_is_super_admin(p_user_id uuid)
RETURNS boolean LANGUAGE sql SECURITY DEFINER STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM admins
    WHERE auth_user_id = p_user_id AND role = 'super' AND is_active = true
  );
$$;

CREATE OR REPLACE FUNCTION check_admin_building_access(p_user_id uuid, p_building_id bigint)
RETURNS boolean LANGUAGE sql SECURITY DEFINER STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM admins
    WHERE auth_user_id = p_user_id
      AND is_active = true
      AND (role = 'super' OR assigned_building_id = p_building_id)
  );
$$;

ALTER TABLE student_allocation_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE algorithm_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE smart_allocation_recommendations ENABLE ROW LEVEL SECURITY;

-- student_allocation_history RLS
CREATE POLICY "alloc_hist_admin_all"
  ON student_allocation_history FOR ALL TO authenticated
  USING (check_admin_building_access(auth.uid(), building_id))
  WITH CHECK (check_admin_building_access(auth.uid(), building_id));

CREATE POLICY "alloc_hist_student_read_own"
  ON student_allocation_history FOR SELECT TO authenticated
  USING (
    student_id IN (
      SELECT id FROM students WHERE auth_user_id = auth.uid()
    )
  );

-- algorithm_configurations RLS
CREATE POLICY "algo_config_admin_read"
  ON algorithm_configurations FOR SELECT TO authenticated
  USING (check_is_admin(auth.uid()));

CREATE POLICY "algo_config_super_write"
  ON algorithm_configurations FOR ALL TO authenticated
  USING (check_is_super_admin(auth.uid()))
  WITH CHECK (check_is_super_admin(auth.uid()));

-- smart_allocation_recommendations RLS
CREATE POLICY "smart_rec_admin_all"
  ON smart_allocation_recommendations FOR ALL TO authenticated
  USING (check_admin_building_access(auth.uid(), building_id))
  WITH CHECK (check_admin_building_access(auth.uid(), building_id));
-- END ORIGINAL MIGRATION: 0009_intelligent_module_schema.sql

-- BEGIN ORIGINAL MIGRATION: 0010_pg_config.sql
-- PG — Hostel Management
-- Migration 0010: Single Generic PG Configuration Table
--
-- Non-destructive, additive migration.
-- Establishes the single property configuration table (`pg_config`) for the deployment.
-- Preserves existing multi-building schema, `buildings` table, `building_id` columns,
-- foreign keys, RLS policies, views, triggers, and all existing data.

-- ============================================================
-- 1. CREATE PG_CONFIG TABLE (SINGLE-RECORD ENFORCED)
-- ============================================================
create table if not exists public.pg_config (
  id           bigint primary key default 1 check (id = 1),
  name         text not null default 'PG',
  address      text default null,
  phone        text default null,
  email        text default null,
  description  text default 'Single Generic PG Management Property',
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- Seed initial single PG property configuration row if empty
insert into public.pg_config (id, name, address, phone, email, description)
values (1, 'PG', null, null, null, null)
on conflict (id) do nothing;

-- Keep updated_at fresh on pg_config updates
drop trigger if exists trg_pg_config_updated on public.pg_config;
create trigger trg_pg_config_updated
  before update on public.pg_config
  for each row execute function set_updated_at();

-- ============================================================
-- 2. ROW-LEVEL SECURITY (RLS) POLICIES FOR PG_CONFIG
-- ============================================================
alter table public.pg_config enable row level security;

-- Read access: All authenticated users (students & staff) can read PG configuration
drop policy if exists "pg_config_read_authenticated" on public.pg_config;
create policy "pg_config_read_authenticated"
  on public.pg_config for select to authenticated
  using (true);

-- Read access: Anonymous users (for public view) can read PG configuration
drop policy if exists "pg_config_read_anon" on public.pg_config;
create policy "pg_config_read_anon"
  on public.pg_config for select to anon
  using (true);

-- Write access: Admin users only
drop policy if exists "pg_config_write_admin" on public.pg_config;
create policy "pg_config_write_admin"
  on public.pg_config for all to authenticated
  using (
    exists (
      select 1 from admins
      where auth_user_id = auth.uid() and is_active = true
    )
  )
  with check (
    exists (
      select 1 from admins
      where auth_user_id = auth.uid() and is_active = true
    )
  );
-- END ORIGINAL MIGRATION: 0010_pg_config.sql

-- BEGIN ORIGINAL MIGRATION: 0011_authorization_hardening.sql
-- PG - Authorization hardening
-- Additive migration. Apply only after review in the target Supabase project.
-- Replaces permissive authenticated policies with ownership and admin scope checks.

create or replace function app_is_active_admin(p_user_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from admins
    where auth_user_id = p_user_id
      and is_active = true
  );
$$;

create or replace function app_is_super_admin(p_user_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from admins
    where auth_user_id = p_user_id
      and role = 'super'
      and is_active = true
  );
$$;

create or replace function app_can_admin_building(
  p_user_id uuid,
  p_building_id bigint
)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from admins
    where auth_user_id = p_user_id
      and is_active = true
      and (
        role = 'super'
        or (p_building_id is not null and assigned_building_id = p_building_id)
      )
  );
$$;

create or replace function app_is_student_owner(
  p_user_id uuid,
  p_student_id bigint
)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from students
    where id = p_student_id
      and auth_user_id = p_user_id
  );
$$;

create or replace function app_admin_can_student(
  p_user_id uuid,
  p_student_id bigint
)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from students s
    where s.id = p_student_id
      and app_can_admin_building(p_user_id, s.building_id)
  );
$$;

-- Core operational tables -------------------------------------------------

drop policy if exists "admins_read_auth" on admins;
drop policy if exists "admins_write_auth" on admins;
create policy "admins_read_self_or_super"
  on admins for select to authenticated
  using (auth_user_id = auth.uid() or app_is_super_admin(auth.uid()));
create policy "admins_write_super"
  on admins for all to authenticated
  using (app_is_super_admin(auth.uid()))
  with check (app_is_super_admin(auth.uid()));

drop policy if exists "students_read_auth" on students;
drop policy if exists "students_write_auth" on students;
create policy "students_read_owner_or_admin"
  on students for select to authenticated
  using (
    app_is_student_owner(auth.uid(), id)
    or app_admin_can_student(auth.uid(), id)
  );
create policy "students_insert_admin"
  on students for insert to authenticated
  with check (app_can_admin_building(auth.uid(), building_id));
create policy "students_update_admin"
  on students for update to authenticated
  using (app_can_admin_building(auth.uid(), building_id))
  with check (app_can_admin_building(auth.uid(), building_id));
create policy "students_delete_admin"
  on students for delete to authenticated
  using (app_can_admin_building(auth.uid(), building_id));

drop policy if exists "fee_structures_read_auth" on fee_structures;
drop policy if exists "fee_structures_write_auth" on fee_structures;
create policy "fees_read_owner_or_admin"
  on fee_structures for select to authenticated
  using (
    app_is_student_owner(auth.uid(), student_id)
    or app_admin_can_student(auth.uid(), student_id)
  );
create policy "fees_write_admin"
  on fee_structures for all to authenticated
  using (app_admin_can_student(auth.uid(), student_id))
  with check (app_admin_can_student(auth.uid(), student_id));

drop policy if exists "payments_read_auth" on payments;
drop policy if exists "payments_write_auth" on payments;
create policy "payments_read_owner_or_admin"
  on payments for select to authenticated
  using (
    app_is_student_owner(auth.uid(), student_id)
    or app_admin_can_student(auth.uid(), student_id)
  );
create policy "payments_write_admin"
  on payments for all to authenticated
  using (app_admin_can_student(auth.uid(), student_id))
  with check (app_admin_can_student(auth.uid(), student_id));

drop policy if exists "complaints_read_auth" on complaints;
drop policy if exists "complaints_write_auth" on complaints;
create policy "complaints_read_owner_or_admin"
  on complaints for select to authenticated
  using (
    app_is_student_owner(auth.uid(), student_id)
    or app_admin_can_student(auth.uid(), student_id)
  );
create policy "complaints_insert_owner"
  on complaints for insert to authenticated
  with check (
    app_is_student_owner(auth.uid(), student_id)
    and (
      building_id is null
      or building_id = (select s.building_id from students s where s.id = student_id)
    )
  );
create policy "complaints_update_admin"
  on complaints for update to authenticated
  using (app_admin_can_student(auth.uid(), student_id))
  with check (app_admin_can_student(auth.uid(), student_id));
create policy "complaints_delete_admin"
  on complaints for delete to authenticated
  using (app_admin_can_student(auth.uid(), student_id));

drop policy if exists "rcr_read_auth" on room_change_requests;
drop policy if exists "rcr_write_auth" on room_change_requests;
create policy "room_requests_read_owner_or_admin"
  on room_change_requests for select to authenticated
  using (
    app_is_student_owner(auth.uid(), student_id)
    or app_admin_can_student(auth.uid(), student_id)
  );
create policy "room_requests_insert_owner"
  on room_change_requests for insert to authenticated
  with check (
    app_is_student_owner(auth.uid(), student_id)
    and (
      current_bed_id is null
      or exists (
        select 1 from beds b
        where b.id = current_bed_id
          and b.student_id = student_id
      )
    )
    and (
      requested_unit_id is null
      or exists (
        select 1
        from units u
        join students s on s.id = student_id
        where u.id = requested_unit_id
          and u.building_id = s.building_id
      )
    )
  );
create policy "room_requests_update_admin"
  on room_change_requests for update to authenticated
  using (app_admin_can_student(auth.uid(), student_id))
  with check (app_admin_can_student(auth.uid(), student_id));
create policy "room_requests_delete_admin"
  on room_change_requests for delete to authenticated
  using (app_admin_can_student(auth.uid(), student_id));

-- Visitors ----------------------------------------------------------------

drop policy if exists "visitors_read_auth" on visitors;
drop policy if exists "visitors_write_auth" on visitors;
create policy "visitors_read_owner_or_admin"
  on visitors for select to authenticated
  using (
    (student_id is not null and app_is_student_owner(auth.uid(), student_id))
    or app_can_admin_building(auth.uid(), building_id)
  );
create policy "visitors_insert_owner_or_admin"
  on visitors for insert to authenticated
  with check (
    (
      student_id is not null
      and app_is_student_owner(auth.uid(), student_id)
      and building_id = (select s.building_id from students s where s.id = student_id)
    )
    or app_can_admin_building(auth.uid(), building_id)
  );
create policy "visitors_update_owner_or_admin"
  on visitors for update to authenticated
  using (
    app_can_admin_building(auth.uid(), building_id)
    or (
      student_id is not null
      and app_is_student_owner(auth.uid(), student_id)
      and status = 'Pending'
    )
  )
  with check (
    app_can_admin_building(auth.uid(), building_id)
    or (
      student_id is not null
      and app_is_student_owner(auth.uid(), student_id)
      and status = 'Pending'
    )
  );
create policy "visitors_delete_owner_or_admin"
  on visitors for delete to authenticated
  using (
    app_can_admin_building(auth.uid(), building_id)
    or (
      student_id is not null
      and app_is_student_owner(auth.uid(), student_id)
      and status = 'Pending'
    )
  );

-- Accommodation compatibility --------------------------------------------

drop policy if exists "units_read_public" on units;
create policy "units_read_anon"
  on units for select to anon
  using (true);
create policy "units_read_admin_or_student"
  on units for select to authenticated
  using (
    app_is_super_admin(auth.uid())
    or exists (
      select 1
      from admins a
      where a.auth_user_id = auth.uid()
        and a.is_active = true
        and a.role = 'building_staff'
        and a.assigned_building_id = units.building_id
    )
    or exists (
      select 1
      from students s
      where s.auth_user_id = auth.uid()
        and s.building_id = units.building_id
    )
  );

drop policy if exists "beds_read_public" on beds;
create policy "beds_read_admin_or_owner"
  on beds for select to authenticated
  using (
    exists (
      select 1
      from units u
      where u.id = beds.unit_id
        and app_can_admin_building(auth.uid(), u.building_id)
    )
    or (beds.student_id is not null and app_is_student_owner(auth.uid(), beds.student_id))
  );

drop policy if exists "buildings_write_auth" on buildings;
create policy "buildings_write_super"
  on buildings for all to authenticated
  using (app_is_super_admin(auth.uid()))
  with check (app_is_super_admin(auth.uid()));

drop policy if exists "units_write_auth" on units;
create policy "units_write_scoped_admin"
  on units for all to authenticated
  using (app_can_admin_building(auth.uid(), building_id))
  with check (app_can_admin_building(auth.uid(), building_id));

drop policy if exists "beds_write_auth" on beds;
create policy "beds_write_scoped_admin"
  on beds for all to authenticated
  using (
    exists (
      select 1 from units u
      where u.id = unit_id
        and app_can_admin_building(auth.uid(), u.building_id)
    )
  )
  with check (
    exists (
      select 1 from units u
      where u.id = unit_id
        and app_can_admin_building(auth.uid(), u.building_id)
    )
  );

-- Public room availability projection. It intentionally exposes no bed rows,
-- student IDs, student names, or contact information.
drop view if exists public_room_availability;
create view public_room_availability as
select
  u.id,
  u.building_id,
  u.type,
  u.label,
  u.capacity,
  u.occupied_count,
  u.vacancy_status,
  u.notes,
  u.created_at
from units u
where exists (
  select 1 from beds b where b.unit_id = u.id
);

-- PG-wide public reads remain public; writes are scoped to active admins.
drop policy if exists "announcements_write_auth" on announcements;
create policy "announcements_write_scoped_admin"
  on announcements for all to authenticated
  using (app_can_admin_building(auth.uid(), building_id))
  with check (app_can_admin_building(auth.uid(), building_id));

drop policy if exists "food_menu_write_auth" on food_menu;
create policy "food_menu_write_scoped_admin"
  on food_menu for all to authenticated
  using (app_can_admin_building(auth.uid(), building_id))
  with check (app_can_admin_building(auth.uid(), building_id));

-- Maintenance is a property/section expense, not a student-owned record.
drop policy if exists "maintenance_read_auth" on maintenance;
drop policy if exists "maintenance_write_auth" on maintenance;
create policy "maintenance_read_admin"
  on maintenance for select to authenticated
  using (app_can_admin_building(auth.uid(), building_id));
create policy "maintenance_write_admin"
  on maintenance for all to authenticated
  using (app_can_admin_building(auth.uid(), building_id))
  with check (app_can_admin_building(auth.uid(), building_id));

-- pg_config is a singleton property setting; only active super admins write it.
drop policy if exists "pg_config_write_admin" on public.pg_config;
create policy "pg_config_write_super"
  on public.pg_config for all to authenticated
  using (app_is_super_admin(auth.uid()))
  with check (app_is_super_admin(auth.uid()));

-- Aadhaar documents are admin-only; make the bucket private as well as policy-protected.
update storage.buckets
set public = false
where id = 'aadhaar';

drop policy if exists "aadhaar_select_public" on storage.objects;
drop policy if exists "aadhaar_insert_auth" on storage.objects;
drop policy if exists "aadhaar_update_auth" on storage.objects;
drop policy if exists "aadhaar_delete_auth" on storage.objects;
create policy "aadhaar_select_admin"
  on storage.objects for select to authenticated
  using (bucket_id = 'aadhaar' and app_is_active_admin(auth.uid()));
create policy "aadhaar_insert_admin"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'aadhaar' and app_is_active_admin(auth.uid()));
create policy "aadhaar_update_admin"
  on storage.objects for update to authenticated
  using (bucket_id = 'aadhaar' and app_is_active_admin(auth.uid()))
  with check (bucket_id = 'aadhaar' and app_is_active_admin(auth.uid()));
create policy "aadhaar_delete_admin"
  on storage.objects for delete to authenticated
  using (bucket_id = 'aadhaar' and app_is_active_admin(auth.uid()));
-- END ORIGINAL MIGRATION: 0011_authorization_hardening.sql

-- BEGIN ORIGINAL MIGRATION: 0012_primary_owner.sql
-- Run as the installation operator. The empty table freezes destructive staff writes.
create table public.installation_owner (
  singleton boolean primary key default true check (singleton),
  auth_user_id uuid not null references auth.users(id) on delete restrict
    references public.admins(auth_user_id) on delete restrict
);
alter table public.installation_owner enable row level security;
revoke all on public.installation_owner from public, anon, authenticated, service_role;
grant select on public.installation_owner to authenticated, service_role;
create policy owner_visible_to_super on public.installation_owner for select
  to authenticated using (public.app_is_super_admin(auth.uid()));

create function public.check_owner_assignment() returns trigger
language plpgsql set search_path = '' as $$
begin
  perform 1 from public.admins where auth_user_id = new.auth_user_id
    and role = 'super' and is_active for update;
  if not found then
    raise exception 'Owner requires a verified, linked active superadmin';
  end if;
  return new;
end;
$$;
create trigger validate_owner before insert on public.installation_owner
for each row execute function public.check_owner_assignment();

create function public.guard_owner_admin() returns trigger
language plpgsql security definer set search_path = '' as $$
declare owner_id uuid;
begin
  select auth_user_id into owner_id from public.installation_owner;
  if owner_id is null then
    raise exception using errcode = '42501', message = 'Staff changes require operator assignment of the primary owner';
  end if;
  if old.auth_user_id = owner_id then
    raise exception using errcode = '42501', message = 'Staff management cannot modify the primary owner';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
create trigger protect_primary_owner before update or delete on public.admins
for each row execute function public.guard_owner_admin();
revoke execute on function public.check_owner_assignment(), public.guard_owner_admin()
  from public, anon, authenticated, service_role;
revoke truncate, trigger, references on public.admins from public, anon, authenticated, service_role;

-- Only a trusted operator can bootstrap new staff before owner assignment.
create policy staff_insert_requires_owner on public.admins as restrictive
  for insert to authenticated
  with check (exists (select 1 from public.installation_owner));
-- END ORIGINAL MIGRATION: 0012_primary_owner.sql

-- BEGIN ORIGINAL MIGRATION: 20261201110353_owner_profile_grants.sql
-- Provisioning links a new Auth identity on the server. Browser staff management
-- only needs to toggle access or delete a delegated profile.
revoke all on public.admins from public, anon, authenticated;
grant select, delete on public.admins to authenticated;
grant update (is_active) on public.admins to authenticated;
grant select, insert, update, delete on public.admins to service_role;
revoke all on public.installation_owner from public, anon, authenticated, service_role;
grant select on public.installation_owner to authenticated, service_role;
-- END ORIGINAL MIGRATION: 20261201110353_owner_profile_grants.sql

-- BEGIN ORIGINAL MIGRATION: 20261201110518_building_permissions.sql
-- Effective privileges are explicit, including hosted projects that grant ALL by default.
do $$
declare t text;
begin
  foreach t in array array['students','buildings','units','beds','fee_structures','payments',
    'complaints','room_change_requests','visitors','announcements','food_menu','maintenance',
    'pg_config','smart_allocation_recommendations','student_allocation_history','algorithm_configurations'] loop
    execute format('revoke all on public.%I from public, anon, authenticated',t);
    execute format('grant select, insert, update, delete on public.%I to authenticated, service_role',t);
  end loop;
end $$;
grant usage,select on all sequences in schema public to authenticated, service_role;
revoke update on all sequences in schema public from public,anon,authenticated;

create schema if not exists hostel_private;
revoke all on schema hostel_private from public, anon, authenticated;
grant usage on schema hostel_private to authenticated;

create function hostel_private.shared_building(b bigint) returns boolean
language sql stable security definer set search_path='' as $$
 select public.app_can_admin_building(auth.uid(),b)
 or (b is null and public.app_is_active_admin(auth.uid()))
 or exists(select from public.students where auth_user_id=auth.uid() and status='active'
   and (b is null or building_id=b))
$$;
revoke all on function hostel_private.shared_building(bigint) from public;
grant execute on function hostel_private.shared_building(bigint) to authenticated;

drop policy buildings_read_public on buildings;
create policy buildings_read_member on buildings for select to authenticated using(hostel_private.shared_building(id));
drop policy announcements_read_public on announcements;
create policy announcements_read_member on announcements for select to authenticated using(hostel_private.shared_building(building_id));
drop policy food_menu_read_public on food_menu;
create policy menu_read_member on food_menu for select to authenticated using(hostel_private.shared_building(building_id));
drop policy pg_config_read_anon on public.pg_config;
alter policy pg_config_read_authenticated on public.pg_config using(hostel_private.shared_building(null));
alter view vw_enriched_room_state set (security_invoker=true);
revoke all on vw_enriched_room_state from public,anon,authenticated;
grant select on vw_enriched_room_state to authenticated;
alter policy units_read_admin_or_student on units using(hostel_private.shared_building(building_id));
create or replace function public.app_is_student_owner(p_user_id uuid,p_student_id bigint)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.students where id=p_student_id and auth_user_id=p_user_id and status='active')
$$;

-- Resident requests may be submitted or withdrawn while pending. Decisions belong to staff.
alter policy visitors_insert_owner_or_admin on visitors with check (
 (student_id is null or exists(select from students s where s.id=visitors.student_id and s.building_id=visitors.building_id))
 and (app_can_admin_building(auth.uid(),building_id) or
   (app_is_student_owner(auth.uid(),student_id) and status='Pending' and entered_at is null
    and exited_at is null and decision_note is null and id_proof_note is null)));
alter policy visitors_update_owner_or_admin on visitors
 using(app_can_admin_building(auth.uid(),building_id))
 with check(app_can_admin_building(auth.uid(),building_id) and (student_id is null or
   exists(select from students s where s.id=visitors.student_id and s.building_id=visitors.building_id)));
alter policy room_requests_insert_owner on room_change_requests with check (
 status='Pending' and app_is_student_owner(auth.uid(),student_id)
 and exists(select from students s where s.id=room_change_requests.student_id
 and (room_change_requests.current_bed_id is null or s.bed_id=room_change_requests.current_bed_id)
 and (requested_unit_id is null or exists(select from units u where u.id=requested_unit_id and u.building_id=s.building_id))));
create policy room_request_withdraw on room_change_requests for delete to authenticated
 using(status='Pending' and app_is_student_owner(auth.uid(),student_id));
alter policy complaints_insert_owner on complaints with check(status='Unsolved' and app_is_student_owner(auth.uid(),student_id)
 and exists(select from students s where s.id=complaints.student_id and (complaints.building_id is null or s.building_id=complaints.building_id)
 and (complaints.unit_id is null or exists(select from beds b where b.id=s.bed_id and b.unit_id=complaints.unit_id))));
revoke update on complaints,room_change_requests from authenticated;
grant update(status) on complaints,room_change_requests to authenticated;
alter policy smart_rec_admin_all on smart_allocation_recommendations with check (
 app_can_admin_building(auth.uid(),building_id) and exists(select from students s where s.id=student_id
 and s.building_id=smart_allocation_recommendations.building_id)
 and (selected_bed_id is null or exists(select from beds b join units u on u.id=b.unit_id
 where b.id=selected_bed_id and u.building_id=smart_allocation_recommendations.building_id)));
revoke insert,update,delete on student_allocation_history from authenticated;

-- An operator-supplied Auth app_metadata payload is processed inside GoTrue's
-- user creation transaction. Any profile conflict rolls back the Auth insert.
create function hostel_private.provision_profile() returns trigger language plpgsql security definer set search_path='' as $$
declare p jsonb := new.raw_app_meta_data->'pg_provision'; actor public.admins; s public.students;
begin
 if p is null or (tg_op='UPDATE' and old.raw_app_meta_data->'pg_provision' is not null) then return new; end if;
 select * into strict actor from public.admins where auth_user_id=(p->>'actor')::uuid and is_active for share;
 if p->>'kind'='student' then
   select * into strict s from public.students where id=(p->>'student')::bigint for update;
   if s.status <> 'active' or s.auth_user_id is not null or new.email<>s.mobile||'@pg.local'
    or (actor.role<>'super' and (actor.assigned_building_id is null or s.building_id is distinct from actor.assigned_building_id))
    then raise exception 'Resident provisioning denied'; end if;
   update public.students set auth_user_id=new.id where id=s.id;
 elsif p->>'kind'='admin' and actor.role='super' and exists(select from public.installation_owner) then
   insert into public.admins(auth_user_id,username,name,mobile,role,assigned_building_id)
   values(new.id,new.email,p->>'name',p->>'mobile',(p->>'role')::public.admin_role,(p->>'building')::bigint);
 else raise exception 'Provisioning denied'; end if;
 return new;
end $$;
create trigger link_pg_profile after insert or update of raw_app_meta_data on auth.users for each row execute function hostel_private.provision_profile();
revoke execute on function hostel_private.provision_profile() from public, anon,authenticated,service_role;

revoke insert,update on students from authenticated;
grant insert(name,mobile,building_id,course,college_id,parent_mobile,branch,aadhaar_number,notes,status,
 dob,joining_date,emergency_contact_name,emergency_contact_relation,emergency_contact_mobile,is_veg,dietary_notes,sleep_schedule,study_habit),
 update(name,mobile,building_id,course,college_id,parent_mobile,branch,aadhaar_number,notes,status,
 dob,joining_date,emergency_contact_name,emergency_contact_relation,emergency_contact_mobile,is_veg,dietary_notes,sleep_schedule,study_habit) on students to authenticated;
-- Keep legacy helpers used by existing policies private to signed-in sessions.
do $$
declare f regprocedure;
begin
 for f in select oid::regprocedure from pg_proc where pronamespace='public'::regnamespace
 and (proname like 'app_%' or proname like 'check_%' or proname in ('recompute_unit_occupancy','trg_bed_after_change','set_updated_at')) loop
   execute format('revoke execute on function %s from public,anon',f);
   execute format('grant execute on function %s to authenticated',f);
 end loop;
end $$;
-- END ORIGINAL MIGRATION: 20261201110518_building_permissions.sql

-- BEGIN ORIGINAL MIGRATION: 20261201110524_private_documents.sql
drop policy units_read_anon on units;
drop view public_room_availability;
create view public_room_availability with (security_barrier=true) as
 select u.id,u.building_id,u.type,u.label,u.capacity,u.occupied_count,u.vacancy_status
 from units u where exists(select from beds b where b.unit_id=u.id);
create view public_building_prices with (security_barrier=true) as
 select id,name,yearly_fee,electricity_fee from buildings;
revoke all on public_room_availability,public_building_prices from public,anon,authenticated;
grant select on public_room_availability,public_building_prices to anon,authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('aadhaar','aadhaar',false,5242880,array['image/png','image/jpeg'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
drop policy aadhaar_select_admin on storage.objects;
drop policy aadhaar_insert_admin on storage.objects;
drop policy aadhaar_update_admin on storage.objects;
drop policy aadhaar_delete_admin on storage.objects;
create policy private_identity_documents on storage.objects as restrictive for all to anon,authenticated
 using(bucket_id <> 'aadhaar') with check(bucket_id <> 'aadhaar');

-- This queue survives Storage outages. Only the operator/worker can inspect keys.
create table hostel_private.document_removals(path text primary key, queued_at timestamptz not null default now());
create function public.set_resident_document(p_actor uuid,p_student bigint,p_previous text,p_path text)
returns void language plpgsql security definer set search_path='' as $$
declare s public.students;
begin
 select * into strict s from public.students where id=p_student for update;
 if not public.app_can_admin_building(p_actor,s.building_id) then raise exception 'Document access denied'; end if;
 if s.aadhaar_image_url is distinct from p_previous then raise exception 'Document changed. Refresh the profile.'; end if;
 if p_path is not null and p_path !~ ('^'||s.id||'/[0-9a-f-]{36}$') then raise exception 'Invalid document key'; end if;
 update public.students set aadhaar_image_url=p_path where id=s.id;
 if p_previous ~ ('^'||s.id||'/[0-9a-f-]{36}$') then
   insert into hostel_private.document_removals(path) values(p_previous) on conflict do nothing;
 end if;
end $$;
revoke all on function public.set_resident_document(uuid,bigint,text,text) from public,anon,authenticated;
grant execute on function public.set_resident_document(uuid,bigint,text,text) to service_role;
-- END ORIGINAL MIGRATION: 20261201110524_private_documents.sql

-- BEGIN ORIGINAL MIGRATION: 20261201110529_transactions.sql
-- Existing financial history is preserved. Reconciliation is read-only.
alter table payments add column submission_ref uuid unique,
 add column actor_id uuid, add column reverses_id bigint unique references payments(id) on delete restrict;
alter table payments drop constraint payments_amount_check;
alter table payments add constraint payment_direction check (
 (reverses_id is null and amount>0) or (reverses_id is not null and amount<0 and length(trim(transaction_notes))>0));
alter table payments drop constraint payments_student_id_fkey;
alter table payments add foreign key(student_id) references students(id) on delete restrict;
revoke insert,update,delete on payments from authenticated;
revoke delete,update on fee_structures from authenticated;
create function hostel_private.derive_fee() returns trigger language plpgsql set search_path='' as $$
begin
 if tg_op='INSERT' then new.total_paid:=0; end if;
 new.total_payable:=new.yearly_fee+new.electricity_fee+new.non_refundable_fee;
 new.balance_amount:=new.total_payable-new.total_paid;
 new.payment_status:=case when new.balance_amount<=0 then 'Fully Paid'::public.payment_status
  when new.total_paid>0 then 'Partially Paid'::public.payment_status else 'Pending'::public.payment_status end;
 return new;
end $$;
create trigger derive_fee before insert or update on fee_structures for each row execute function hostel_private.derive_fee();
grant update(payment_plan,yearly_fee,electricity_fee,non_refundable_fee) on fee_structures to authenticated;

create view payment_reconciliation with (security_invoker=true) as
 select f.student_id,f.total_paid,coalesce(sum(p.amount),0) as receipt_total,f.balance_amount,f.total_payable
 from fee_structures f left join payments p on p.student_id=f.student_id group by f.id
 having f.total_paid<>coalesce(sum(p.amount),0) or f.balance_amount<>f.total_payable-coalesce(sum(p.amount),0)
 union all select p.student_id,null,sum(p.amount),null,null from payments p
 where not exists(select from fee_structures f where f.student_id=p.student_id) group by p.student_id;
revoke all on payment_reconciliation from public,anon,authenticated;
grant select on payment_reconciliation to authenticated;

create function public.record_rent(p_student bigint,p_ref uuid,p_amount numeric,p_mode payment_mode,p_method payment_method,
 p_date date,p_note text,p_reverses bigint default null) returns payments
language plpgsql security definer set search_path=public,pg_temp as $$
declare actor admins; fee fee_structures; receipt payments; original payments; section bigint; collected numeric;
begin
 select building_id into strict section from students where id=p_student for share;
 select * into strict actor from admins where auth_user_id=auth.uid() and is_active
 and (role='super' or assigned_building_id=section) for share;
 select * into strict fee from fee_structures where student_id=p_student for update;
 if p_ref is null or p_amount is null or p_amount<>round(p_amount,2) or p_amount='NaN'::numeric
 or p_date is null or p_mode is null or (p_mode='Online')<>(p_method is not null)
 then raise exception 'Invalid receipt fields'; end if;
 select * into receipt from payments where submission_ref=p_ref;
 if found then
   if (receipt.student_id,receipt.actor_id,receipt.amount,receipt.payment_mode,receipt.payment_method,
       receipt.payment_date,receipt.transaction_notes,receipt.reverses_id) is distinct from
      (p_student,actor.auth_user_id,p_amount,p_mode,p_method,p_date,p_note,p_reverses)
    then raise exception 'Submission reference used for different receipt'; end if;
   return receipt;
 end if;
 select coalesce(sum(amount),0) into collected from payments where student_id=p_student;
 if fee.total_paid<>collected or fee.balance_amount<>fee.total_payable-collected then
   raise exception 'Reconcile the existing fee balance before recording a receipt'; end if;
 if p_reverses is not null then
   select * into strict original from payments where id=p_reverses and student_id=p_student and reverses_id is null;
   if actor.role<>'super' or nullif(trim(p_note),'') is null or p_amount<>-original.amount or
    (p_mode,p_method) is distinct from (original.payment_mode,original.payment_method)
    then raise exception 'Invalid payment reversal'; end if;
 elsif p_amount<=0 then raise exception 'Enter a positive payment amount'; end if;
 insert into payments(student_id,amount,payment_mode,payment_method,payment_date,received_by,actor_id,transaction_notes,submission_ref,reverses_id)
 values(p_student,p_amount,p_mode,p_method,p_date,coalesce(actor.name,actor.username),actor.auth_user_id,p_note,p_ref,p_reverses)
 returning * into receipt;
 update fee_structures set total_paid=collected+p_amount where id=fee.id;
 return receipt;
end $$;
revoke all on function record_rent(bigint,uuid,numeric,payment_mode,payment_method,date,text,bigint) from public,anon;
grant execute on function record_rent(bigint,uuid,numeric,payment_mode,payment_method,date,text,bigint) to authenticated;

create unique index one_bed_per_student on beds(student_id) where student_id is not null;
create unique index one_student_per_bed on students(bed_id) where bed_id is not null;
create unique index one_open_allocation on student_allocation_history(student_id) where released_at is null;
alter table beds add constraint bed_occupied_consistent check(is_occupied=(student_id is not null)) not valid;
-- Strict new writes. Flag inconsistent historical assignments for operator review.
revoke update,insert on beds from authenticated;
grant update(label),insert(unit_id,label,is_occupied) on beds to authenticated;
create function hostel_private.guard_bed() returns trigger language plpgsql as $$
begin
 if tg_op='DELETE' and old.is_occupied then raise exception 'Release the occupied bed first'; end if;
 if tg_op='DELETE' then return old; end if;
 return new;
end $$;
create trigger guard_occupied_bed before delete on beds for each row execute function hostel_private.guard_bed();
revoke delete on students from authenticated;
revoke update(building_id,status) on students from authenticated;
revoke update on units from authenticated;
grant update(label,notes) on units to authenticated;
create or replace function public.trg_bed_after_change() returns trigger
language plpgsql security definer set search_path=public,pg_temp as $$
declare unit bigint:=coalesce(new.unit_id,old.unit_id);
begin
 perform 1 from units where id=unit for update;
 perform recompute_unit_occupancy(unit);
 return null;
end $$;

create function public.place_resident(p_student bigint,p_bed bigint,p_expected bigint,p_section bigint default null,
 p_status student_status default null) returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare s students; dest beds; section bigint; next_status student_status;
begin
 select * into strict s from students where id=p_student for update;
 section:=coalesce(p_section,s.building_id);
 next_status:=coalesce(p_status,s.status);
 perform 1 from admins where auth_user_id=auth.uid() and is_active and
 (role='super' or (assigned_building_id=s.building_id and assigned_building_id=section)) for share;
 if not found then raise exception 'Placement access denied'; end if;
 if s.bed_id is distinct from p_expected then raise exception 'Assignment changed. Refresh and try again.'; end if;
 if p_bed is not null then
   select b.* into strict dest from beds b join units u on u.id=b.unit_id where b.id=p_bed and u.building_id=section for update of b;
   if next_status<>'active' or (dest.is_occupied and dest.student_id is distinct from s.id) then raise exception 'Bed unavailable'; end if;
 end if;
 if s.bed_id is distinct from p_bed then
   if s.bed_id is not null then
     update beds set student_id=null,is_occupied=false where id=s.bed_id and student_id=s.id;
     if not found then raise exception 'Reconcile conflicting existing assignment'; end if;
   end if;
   update student_allocation_history set released_at=now(),release_reason=case when p_bed is null then 'Released' else 'Transferred' end
    where student_id=s.id and released_at is null;
   if p_bed is not null then
     update beds set student_id=s.id,is_occupied=true where id=p_bed;
     insert into student_allocation_history(student_id,building_id,unit_id,bed_id) values(s.id,section,dest.unit_id,dest.id);
   end if;
 end if;
 update students set bed_id=p_bed,building_id=section,status=next_status where id=s.id;
end $$;
revoke all on function place_resident(bigint,bigint,bigint,bigint,student_status) from public,anon;
grant execute on function place_resident(bigint,bigint,bigint,bigint,student_status) to authenticated;
-- END ORIGINAL MIGRATION: 20261201110529_transactions.sql

-- BEGIN ORIGINAL MIGRATION: 20261201112553_verified_recovery.sql
-- Recovery looks up provider-confirmed Auth channels only. Profile mobile is contact data.
create table hostel_private.recovery_limits (
 account_id uuid primary key references auth.users(id) on delete cascade,
 window_start timestamptz not null, sent_at timestamptz not null,
 sends integer not null, attempts integer not null
);
create function public.recovery_gate(p_portal text,p_contact text,p_action text) returns uuid
language plpgsql security definer set search_path='' as $$
declare target uuid; allowed uuid;
begin
 if p_portal='admin' then
  select u.id into target from auth.users u join public.admins a on a.auth_user_id=u.id
   where a.is_active and u.email_confirmed_at is not null and lower(u.email)=p_contact and p_contact not like '%@pg.local';
 elsif p_portal='student' then
  select u.id into target from auth.users u join public.students s on s.auth_user_id=u.id
   where s.status='active' and u.phone_confirmed_at is not null and ltrim(u.phone,'+')=ltrim(p_contact,'+');
 end if;
 if target is null then return null; end if;
 if p_action='request' then
  insert into hostel_private.recovery_limits as r values(target,now(),now(),1,0)
  on conflict(account_id) do update set
   window_start=case when r.window_start<=now()-interval '15 minutes' then now() else r.window_start end,
   sends=case when r.window_start<=now()-interval '15 minutes' then 1 else r.sends+1 end,
   sent_at=now(),attempts=0
  where r.sent_at<=now()-interval '60 seconds' and (r.window_start<=now()-interval '15 minutes' or r.sends<3)
  returning account_id into allowed;
 elsif p_action='verify' then
  update hostel_private.recovery_limits set attempts=attempts+1 where account_id=target
   and attempts<5 and sent_at>now()-interval '10 minutes' returning account_id into allowed;
 end if;
 return allowed;
end $$;
revoke all on function public.recovery_gate(text,text,text) from public,anon,authenticated;
grant execute on function public.recovery_gate(text,text,text) to service_role;
-- END ORIGINAL MIGRATION: 20261201112553_verified_recovery.sql

-- BEGIN ORIGINAL MIGRATION: 20261201155437_admission_and_receipts.sql
revoke create on schema public from public,anon,authenticated;
-- A parent must be in the same building. Historical inconsistencies require
-- operator review before validation, while new rows are checked immediately.
alter table units add unique(id,building_id);
alter table units add constraint unit_parent_section foreign key(parent_unit_id,building_id)
 references units(id,building_id) not valid;
revoke insert on units from authenticated;
grant insert(building_id,parent_unit_id,type,label,capacity) on units to authenticated;

create function public.admit_resident(p_profile jsonb,p_bed bigint) returns students
language plpgsql security invoker set search_path=public,pg_temp as $$
declare s students; b buildings;
begin
 select * into strict b from buildings where id=(p_profile->>'building_id')::bigint;
 insert into students(name,mobile,building_id,course,college_id,parent_mobile,branch,aadhaar_number,notes,status)
 values(p_profile->>'name',p_profile->>'mobile',b.id,p_profile->>'course',p_profile->>'college_id',p_profile->>'parent_mobile',
  p_profile->>'branch',p_profile->>'aadhaar_number',p_profile->>'notes',(p_profile->>'status')::student_status)
 returning * into s;
 insert into fee_structures(student_id,yearly_fee,electricity_fee,non_refundable_fee,total_payable,balance_amount)
 values(s.id,b.yearly_fee,b.electricity_fee,b.non_refundable_fee,0,0);
 if p_bed is not null then perform place_resident(s.id,p_bed,null,b.id,s.status); end if;
 select * into strict s from students where id=s.id;
 return s;
end $$;
revoke all on function admit_resident(jsonb,bigint) from public,anon;
grant execute on function admit_resident(jsonb,bigint) to authenticated;

alter table payments add column receipt_payable numeric(10,2),add column receipt_paid numeric(10,2);
create function hostel_private.snapshot_receipt() returns trigger language plpgsql set search_path='' as $$
begin
 if new.submission_ref is not null then
   select total_payable,total_paid+new.amount into strict new.receipt_payable,new.receipt_paid
     from public.fee_structures where student_id=new.student_id;
 end if;
 return new;
end $$;
create trigger snapshot_receipt before insert on payments for each row execute function hostel_private.snapshot_receipt();

-- Exposed historical lookup functions only describe the calling account.
-- The document service is the sole application caller acting on another UUID.
create function hostel_private.subject_allowed(subject uuid) returns boolean
language sql stable set search_path='' as $$
 select subject=auth.uid() or current_setting('role',true)='service_role'
$$;
revoke all on function hostel_private.subject_allowed(uuid) from public;
grant execute on function hostel_private.subject_allowed(uuid) to authenticated,service_role;
create or replace function public.app_is_active_admin(p_user_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select hostel_private.subject_allowed(p_user_id) and exists(select from public.admins where auth_user_id=p_user_id and is_active)
$$;
create or replace function public.app_is_super_admin(p_user_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select hostel_private.subject_allowed(p_user_id) and exists(select from public.admins where auth_user_id=p_user_id and is_active and role='super')
$$;
create or replace function public.app_can_admin_building(p_user_id uuid,p_building_id bigint) returns boolean
language sql stable security definer set search_path='' as $$
 select hostel_private.subject_allowed(p_user_id) and exists(select from public.admins where auth_user_id=p_user_id
 and is_active and (role='super' or assigned_building_id=p_building_id))
$$;
create or replace function public.app_is_student_owner(p_user_id uuid,p_student_id bigint) returns boolean
language sql stable security definer set search_path='' as $$
 select hostel_private.subject_allowed(p_user_id) and exists(select from public.students where id=p_student_id and auth_user_id=p_user_id and status='active')
$$;
create or replace function public.check_is_admin(p_user_id uuid) returns boolean language sql stable set search_path='' as $$
 select public.app_is_active_admin(p_user_id)
$$;
create or replace function public.check_is_super_admin(p_user_id uuid) returns boolean language sql stable set search_path='' as $$
 select public.app_is_super_admin(p_user_id)
$$;
create or replace function public.check_admin_building_access(p_user_id uuid,p_building_id bigint) returns boolean language sql stable set search_path='' as $$
 select public.app_can_admin_building(p_user_id,p_building_id)
$$;

alter policy students_read_owner_or_admin on public.students using (
 (auth_user_id=auth.uid() and status='active') or public.app_can_admin_building(auth.uid(),building_id));
-- END ORIGINAL MIGRATION: 20261201155437_admission_and_receipts.sql
