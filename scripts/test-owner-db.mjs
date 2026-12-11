import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';

// A disposable in-memory PostgreSQL engine. The caller supplies its module path.
const { PGlite } = await import(process.argv.slice(2).find(arg=>!arg.startsWith('--')) || '@electric-sql/pglite');
const db = new PGlite();
let stage = 'platform fixtures';
try {
  await db.exec(`
    create role anon; create role authenticated; create role service_role bypassrls;
    create schema auth; create schema storage;
    create table auth.users(id uuid primary key, raw_app_meta_data jsonb, email text, email_confirmed_at timestamptz, phone text, phone_confirmed_at timestamptz);
    create function auth.uid() returns uuid language sql stable as
      $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
    grant usage on schema auth to authenticated;
    create table storage.objects(id uuid, bucket_id text);
    create table storage.buckets(id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
    alter default privileges in schema public grant all on tables to authenticated, service_role;
  `);
  const upgrade = process.argv.includes('--upgrade');
  const dir = new URL('../supabase/migrations/', import.meta.url);
  const files = (await readdir(dir)).filter(f => f.endsWith('.sql')).sort();
  const baselines = files.filter(f => f.endsWith('_pg_updated_baseline.sql'));
  assert.equal(baselines.length, 1, 'Exactly one PG Updated baseline is required');
  assert.equal(files[0], baselines[0], 'New migrations must follow the baseline');
  const historyDir = new URL('../supabase/history/original-migrations/', import.meta.url);
  const demoDir = new URL('../supabase/demo/', import.meta.url);
  const plan = upgrade
    ? [
        ...(await readdir(historyDir)).filter(f => f.endsWith('.sql')).sort()
          .map(file => ({ file, dir: historyDir, historical: true })),
        ...files.filter(file => file !== baselines[0])
          .map(file => ({ file, dir, historical: false })),
      ]
    : files.map(file => ({ file, dir, historical: false }));
  const ids = Array.from({length: 5}, () => randomUUID());
  async function fixtures() {
    for (const [i,id] of ids.entries()) {
      await db.query('insert into auth.users(id) values ($1)', [id]);
      if (i < 4) await db.query('insert into admins(auth_user_id, username, role, is_active) values ($1,$2,$3,$4)',
        [id, 'fixture-'+i, i < 2 ? 'super' : 'building_staff', i !== 3]);
    }
    await db.query("insert into students(auth_user_id,mobile,name) values ($1,'fictional-owner-test','Fixture')",[ids[4]]);
  }
  for (const migration of plan) {
    const { file, dir, historical } = migration;
    stage = file;
    if (historical && file.startsWith('0012')) await fixtures();
    const sourceDir = historical && /^(0002|0004)_/.test(file) ? demoDir : dir;
    await db.exec(await readFile(new URL(file, sourceDir), 'utf8'));
  }
  if (!upgrade) {
    stage = 'empty baseline verification';
    for (const table of ['students', 'admins', 'buildings', 'installation_owner']) {
      assert.equal((await db.query(`select count(*)::int n from ${table}`)).rows[0].n, 0,
        `The fresh baseline must not seed ${table}`);
    }
    await fixtures();
  }
  async function actor(id) {
    await db.exec('reset role');
    await db.query("select set_config('request.jwt.claim.sub',$1,false)",[id]);
    await db.exec('set role authenticated');
  }
  stage = 'unassigned protections';
  await actor(ids[1]);
  await assert.rejects(db.query('delete from admins where auth_user_id=$1',[ids[0]]), {code:'42501'});
  await assert.rejects(db.query('insert into installation_owner(auth_user_id) values ($1)',[ids[1]]), {code:'42501'});
  await db.exec('reset role');
  await db.query('insert into installation_owner(auth_user_id) values ($1)',[ids[0]]);
  await assert.rejects(db.query('insert into installation_owner(auth_user_id) values ($1)',[ids[1]]), {code:'23505'});
  stage = 'assigned protections';
  for (const id of ids) {
    await actor(id);
    for (const sql of ['delete from admins', 'update admins set is_active=false', "update admins set role='building_staff'", 'update admins set auth_user_id=null']) {
      try {
        const result = await db.query(sql+' where auth_user_id=$1 returning id',[ids[0]]);
        assert.equal(result.rows.length,0);
      } catch (err) { assert.equal(err.code,'42501'); }
    }
  }
  await actor(ids[1]);
  assert.equal((await db.query('update admins set is_active=false where auth_user_id=$1 returning id',[ids[2]])).rows.length,1);
  await db.exec('reset role');
  const result = await db.query('select a.role,a.is_active from auth.users u join admins a on a.auth_user_id=u.id join installation_owner o on o.auth_user_id=u.id where u.id=$1',[ids[0]]);
  assert.deepEqual(result.rows,[{role:'super', is_active:true}]);

  stage = 'internal helper privileges';
  for (const signature of ['public.trg_bed_after_change()', 'public.set_updated_at()',
    'public.recompute_unit_occupancy(bigint)', 'hostel_private.guard_bed()']) {
    assert.equal((await db.query(
      "select has_function_privilege('authenticated',$1,'EXECUTE') allowed", [signature],
    )).rows[0].allowed, false);
  }

  stage = 'authenticated triggers and public projections';
  await db.query("insert into buildings(code,name,short_name,yearly_fee) values ('stanza','Trigger fixture','TF',1000) on conflict(code) do nothing");
  const building = (await db.query("select id from buildings where code='stanza'")).rows[0];
  const unit = (await db.query("insert into units(building_id,type,label) values ($1,'room',$2) returning id",
    [building.id, 'trigger-'+randomUUID()])).rows[0];
  await actor(ids[1]);
  await db.query('update buildings set name=name where id=$1', [building.id]);
  const bed = (await db.query("insert into beds(unit_id,label,is_occupied) values ($1,'Fixture bed',false) returning id", [unit.id])).rows[0];
  assert.deepEqual((await db.query('select capacity,occupied_count from units where id=$1', [unit.id])).rows,
    [{capacity:1, occupied_count:0}]);
  await assert.rejects(db.query('select public.recompute_unit_occupancy($1)', [unit.id]), {code:'42501'});

  await db.exec('reset role; set role anon');
  assert.deepEqual((await db.query('select capacity,occupied_count from public_room_availability where id=$1', [unit.id])).rows,
    [{capacity:1, occupied_count:0}]);
  assert.equal((await db.query('select id from public_building_prices where id=$1', [building.id])).rows.length, 1);
  await assert.rejects(db.query('select * from units where id=$1', [unit.id]), {code:'42501'});
  await assert.rejects(db.query('select * from buildings where id=$1', [building.id]), {code:'42501'});

  await actor(ids[1]);
  await db.query('delete from beds where id=$1', [bed.id]);
  assert.deepEqual((await db.query('select capacity,occupied_count from units where id=$1', [unit.id])).rows,
    [{capacity:0, occupied_count:0}]);
  console.log(`PASS: ${upgrade ? 'historical upgrade' : 'clean baseline'} owner database protections`);
} catch (err) {
  console.error('Failed at',stage, 'code',err.code || err.name, 'message',String(err.message).split('\n')[0].slice(0,140));
  process.exitCode=1;
} finally { await db.close(); }
