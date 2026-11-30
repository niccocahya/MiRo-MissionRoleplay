// Uji migrasi v2 di Postgres lokal (PGlite), tanpa menyentuh Supabase.
//
// Cara jalan (PGlite dipasang di luar repo):
//   PGLITE_DIR=<folder berisi node_modules/@electric-sql/pglite> \
//     node supabase/tests/run_tests.cjs
//
// Urutan: stub skema lama → data lama contoh → migrasi 0001..0011 → tes.
// Ini menguji SQL dan logika (backfill, RPC, idempotensi, RLS lintas akun)
// di atas STUB; staging dengan baseline produksi tetap wajib (DECISIONS H4).

const fs = require('fs');
const path = require('path');
const pgliteDir = process.env.PGLITE_DIR || '.';
const { PGlite } = require(path.join(pgliteDir, 'node_modules/@electric-sql/pglite/dist/index.cjs'));
const { pgcrypto } = require(path.join(pgliteDir, 'node_modules/@electric-sql/pglite/dist/contrib/pgcrypto.cjs'));

const root = path.join(__dirname, '..');
const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');

const A = '00000000-0000-0000-0000-00000000000a'; // Bunda Dinda
const B = '00000000-0000-0000-0000-00000000000b'; // akun lain
const C = '00000000-0000-0000-0000-00000000000c'; // calon pendamping A
const RAFI = '10000000-0000-0000-0000-000000000001';
const NARA = '10000000-0000-0000-0000-000000000002';
const BKID = '10000000-0000-0000-0000-000000000003';

// Misi produksi ber-id uuid; urutan dari gambar langkah (M{n}).
const CHEF_1 = '20000000-0000-4000-8000-000000000001';
const CHEF_2 = '20000000-0000-4000-8000-000000000002';
const CHEF_3 = '20000000-0000-4000-8000-000000000003';
const CHEF_4 = '20000000-0000-4000-8000-000000000004';
const CHEF_10 = '20000000-0000-4000-8000-000000000010';

let failures = 0;
function check(name, cond, detail) {
  if (cond) {
    console.log('  ok  ' + name);
  } else {
    failures++;
    console.log('  GAGAL ' + name + (detail ? ' :: ' + JSON.stringify(detail) : ''));
  }
}

async function as(db, uid, fn) {
  await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub', '${uid}', false);`);
  try {
    return await fn();
  } finally {
    await db.exec(`reset role; select set_config('request.jwt.claim.sub', '', false);`);
  }
}

async function main() {
  const db = new PGlite({ extensions: { pgcrypto } });

  console.log('1. Stub Supabase');
  await db.exec(read('tests/stub_legacy_schema.sql'));

  console.log('2. Baseline produksi + data lama contoh');
  await db.exec(read('migrations/0000_baseline.sql'));
  const now = new Date('2026-11-27T05:00:00Z'); // Jumat 12.00 WIB
  const todayEarlier = new Date(now.getTime() - 2 * 3600e3).toISOString();
  const step = (n) => JSON.stringify([{ image_url: `CHEF/M${n}_1.PNG`, step_number: 1, instructions: ['Langkah'] }]);
  await db.exec(`
    insert into auth.users (id) values ('${A}'), ('${B}'), ('${C}');
    insert into public.parents (id, email, full_name) values
      ('${A}', 'a@contoh.id', 'Dinda'), ('${B}', 'b@contoh.id', 'Lain');
    insert into public.children (id, parent_id, name, age, total_xp) values
      ('${RAFI}', '${A}', 'Rafi', 6, 470), ('${NARA}', '${A}', 'Nara', 5, 155),
      ('${BKID}', '${B}', 'Anak B', 5, 0);
    insert into public.roles_master values ('chef', 'Koki Kecil', 'Little Chef');
    insert into public.achievements_master (id, role_id, title_id) values ('chef_badge', 'chef', 'Koki');
    insert into public.missions_master (id, role_id, title_id, duration_minutes, xp_reward, skills_reward, achievement_reward_id, steps_id) values
      ('${CHEF_10}', 'chef', 'Piknik Koki', 30, 10, '{}', null, '${step(5)}'),
      ('${CHEF_1}', 'chef', 'Salad Pelangi', null, 10, '{"kognitif": 2}', null, '${step(1)}'),
      ('${CHEF_3}', 'chef', 'Bola Biskuit', 15, 10, '{"motorik": "3", "cognitive": 2, "empathy": 0}', 'chef_badge', '${step(3)}'),
      ('${CHEF_2}', 'chef', 'Roti Isi', 15, 10, '{"creativity": 3}', null, '${step(2)}'),
      ('${CHEF_4}', 'chef', 'Jus', null, 25, '{}', null, '${step(4)}');
    insert into public.mission_logs (child_id, role_id, mission_id, status, earned_xp, completed_at) values
      ('${NARA}', 'chef', '${CHEF_1}', 'completed', 20, '${todayEarlier}');
    grant usage on schema public, auth, storage to authenticated;
    grant all on all tables in schema public to authenticated;
    grant all on all tables in schema storage to authenticated;
    grant execute on function auth.uid() to authenticated;
  `);

  console.log('3. Migrasi');
  if (process.env.DEPLOY_FILE) {
    // Uji file gabungan untuk produksi (tool/build_deploy_sql.py).
    await db.exec("create schema if not exists supabase_migrations;");
    await db.exec(read('deploy/v2_production.sql'));
    console.log('  diterapkan deploy/v2_production.sql');
  } else {
    const files = fs.readdirSync(path.join(root, 'migrations')).filter((f) => /^\d{4}_.*\.sql$/.test(f) && !f.startsWith('0099') && !f.startsWith('0000')).sort();
    for (const f of files) {
      await db.exec(read('migrations/' + f));
      console.log('  diterapkan ' + f);
    }
  }
  await db.exec(`grant all on all tables in schema public to authenticated;`);

  console.log('4. Backfill');
  const p = (await db.query(`select plan, plan_source, daily_goal_minutes, fish, onboarding_completed_at is not null as onb from public.parents where id = '${A}'`)).rows[0];
  check('H1: akun lama jadi keluarga legacy', p.plan === 'family' && p.plan_source === 'legacy', p);
  check('H11: akun lama selesai onboarding, target 15', p.onb && p.daily_goal_minutes === 15, p);
  const ms = (await db.query(`select id, duration_minutes, xp_reward, is_capstone, xp_reward_before_v2 from public.missions_master order by id`)).rows;
  const byId = Object.fromEntries(ms.map((m) => [m.id, m]));
  check('H7: durasi kosong → 10', byId[CHEF_3].duration_minutes === 15 && byId[CHEF_4].duration_minutes === 10, ms);
  check('H8/K36: belum ada Misi Puncak otomatis', ms.every((m) => !m.is_capstone), ms);
  check('H2: xp 10 → 20, nilai lain tetap', byId[CHEF_3].xp_reward === 20 && byId[CHEF_10].xp_reward === 20 && byId[CHEF_4].xp_reward === 25, ms);
  check('H2: nilai lama disimpan untuk rollback', byId[CHEF_3].xp_reward_before_v2 === 10, ms);
  const owner = (await db.query(`select role from public.account_members where account_id = '${A}' and user_id = '${A}'`)).rows;
  check('0003: pemilik lama jadi anggota owner', owner.length === 1 && owner[0].role === 'owner', owner);

  console.log('5. RPC complete_mission_run (kasus sama dengan tes Dart)');
  const RUN = '20000000-0000-0000-0000-000000000001';
  const call = (uid, run, kids, photos = 1, mission = CHEF_3) => as(db, uid, () => db.query(
    `select public.complete_mission_run($1, $2, $3::uuid[], $4, $5, $6, false) as r`,
    [run, mission, kids, new Date(now.getTime() - 20 * 60e3).toISOString(), now.toISOString(), photos],
  ));
  const r1 = (await call(A, RUN, [RAFI, NARA])).rows[0].r;
  const xp = Object.fromEntries(r1.participants.map((x) => [x.child_id, x.xp]));
  // repositories_test.dart: Rafi 30 (20 + foto 5 + pertama 5), Nara 25.
  check('Rafi +30, Nara +25 (identik dengan Dart)', xp[RAFI] === 30 && xp[NARA] === 25, r1);
  const kids = Object.fromEntries((await db.query(`select id, total_xp from public.children`)).rows.map((k) => [k.id, k.total_xp]));
  check('total_xp bertambah', kids[RAFI] === 500 && kids[NARA] === 180, kids);
  const stats = (await db.query(`select motoric_score, cognitive_score, empathy_score from public.child_stats where child_id = '${RAFI}'`)).rows[0];
  check('poin skill (alias motorik) masuk, poin 0 diabaikan', stats.motoric_score === 3 && stats.cognitive_score === 2 && stats.empathy_score === 0, stats);
  const prog = (await db.query(`select unlocked_level from public.child_role_progress where child_id = '${RAFI}'`)).rows[0];
  check('child_role_progress dibuat', prog.unlocked_level === 2, prog);
  const badge = (await db.query(`select count(*)::int as n from public.child_achievements where achievement_id = 'chef_badge'`)).rows[0].n;
  check('lencana misi untuk kedua anak', badge === 2, badge);
  const logs = (await db.query(`select earned_xp, run_id is not null as has_run from public.mission_logs where mission_id = '${CHEF_3}' order by earned_xp`)).rows;
  check('mission_logs per anak, bonus di earned_xp (H2), dengan run_id', logs.length === 2 && logs[0].earned_xp === 25 && logs.every((l) => l.has_run), logs);

  const r2 = (await call(A, RUN, [RAFI, NARA])).rows[0].r;
  const logCount = (await db.query(`select count(*)::int as n from public.mission_logs where mission_id = '${CHEF_3}'`)).rows[0].n;
  check('idempoten: run_id sama tidak menulis lagi (QA §5)', JSON.stringify(r2) === JSON.stringify(r1) && logCount === 2, { logCount });

  const r3 = (await call(A, '20000000-0000-0000-0000-000000000002', [RAFI])).rows[0].r;
  check('mengulang misi: replay tanpa XP', r3.participants[0].xp === 0 && r3.participants[0].replay === true, r3);

  console.log('6. Keamanan lintas akun');
  let denied = false;
  try { await call(B, '20000000-0000-0000-0000-000000000003', [RAFI]); } catch (e) { denied = /forbidden/.test(e.message); }
  check('akun B tidak bisa menyelesaikan misi untuk anak A', denied);
  let mixed = false;
  try { await call(A, '20000000-0000-0000-0000-000000000004', [RAFI, BKID]); } catch (e) { mixed = /forbidden/.test(e.message); }
  check('anak dari dua akun dalam satu sesi ditolak', mixed);
  const seenByB = (await as(db, B, () => db.query(`select id from public.children`))).rows.map((r) => r.id);
  check('RLS: B hanya melihat anaknya sendiri', seenByB.length === 1 && seenByB[0] === BKID, seenByB);
  const runsByB = (await as(db, B, () => db.query(`select id from public.mission_runs`))).rows;
  check('RLS: B tidak melihat sesi A', runsByB.length === 0, runsByB);
  let directInsert = false;
  try {
    await as(db, A, () => db.query(`insert into public.mission_runs (id, account_id, mission_id) values (gen_random_uuid(), '${A}', '${CHEF_1}')`));
  } catch (e) { directInsert = true; }
  check('klien tidak bisa menulis mission_runs langsung', directInsert);

  console.log('7. Pendamping (undangan)');
  const code = (await as(db, A, () => db.query(`select public.create_invite() as c`))).rows[0].c;
  check('kode 6 karakter tanpa O/0/I/1', /^[A-HJ-NP-Z2-9]{6}$/.test(code), code);
  const seenByCBefore = (await as(db, C, () => db.query(`select id from public.children`))).rows.length;
  await as(db, C, () => db.query(`select public.redeem_invite($1)`, [code.toLowerCase()]));
  const seenByC = (await as(db, C, () => db.query(`select id from public.children order by name`))).rows.length;
  check('pendamping melihat anak akun A setelah menukar kode', seenByCBefore === 0 && seenByC === 2, { seenByCBefore, seenByC });
  let reuse = false;
  try { await as(db, B, () => db.query(`select public.redeem_invite($1)`, [code])); } catch (e) { reuse = /invalid_code/.test(e.message); }
  check('kode sekali pakai', reuse);
  const del = await as(db, C, () => db.query(`delete from public.children where id = '${NARA}' returning id`));
  check('pendamping tidak bisa menghapus anak (PRD F15)', del.rows.length === 0, del.rows);

  console.log('8. Streak dan ikan');
  await db.exec(`update public.parents set fish = 250, streak_freezes = 1 where id = '${A}'`);
  await as(db, A, () => db.query(`select public.buy_streak_freeze()`));
  const afterBuy = (await db.query(`select fish, streak_freezes from public.parents where id = '${A}'`)).rows[0];
  check('beli pembeku: -100 ikan, +1 pembeku', afterBuy.fish === 150 && afterBuy.streak_freezes === 2, afterBuy);
  let maxed = false;
  try { await as(db, A, () => db.query(`select public.buy_streak_freeze()`)); } catch (e) { maxed = true; }
  check('pembeku maksimal 2', maxed);
  let poor = false;
  try { await as(db, A, () => db.query(`select public.restore_streak((now() at time zone 'Asia/Jakarta')::date - 1)`)); } catch (e) { poor = /not_enough_fish/.test(e.message); }
  check('pulihkan streak butuh 200 ikan', poor);

  console.log('9. Peti harian (0011)');
  let notDone = false;
  try { await as(db, B, () => db.query(`select public.open_daily_chest()`)); } catch (e) { notDone = /quests_not_done/.test(e.message); }
  check('peti terkunci tanpa misi dan foto hari ini', notDone);
  await db.exec(`insert into public.mission_runs (id, account_id, mission_id, completed_at, created_by)
                 values ('00000000-0000-4000-8000-0000000000c1', '${A}', '${CHEF_3}', now(), '${A}');
                 insert into public.memories (account_id, storage_path) values ('${A}', '${A}/x/0.jpg');`);
  const before = (await db.query(`select fish, streak_freezes from public.parents where id = '${A}'`)).rows[0];
  const won = (await as(db, A, () => db.query(`select public.open_daily_chest() as r`))).rows[0].r;
  const after = (await db.query(`select fish, streak_freezes from public.parents where id = '${A}'`)).rows[0];
  const okReward = won.freeze
    ? after.streak_freezes === before.streak_freezes + 1 && after.fish === before.fish
    : won.fish >= 10 && won.fish <= 30 && after.fish === before.fish + won.fish;
  check('peti memberi 10 sampai 30 ikan atau 1 pembeku', okReward, { before, won, after });
  let twice = false;
  try { await as(db, A, () => db.query(`select public.open_daily_chest()`)); } catch (e) { twice = /chest_already_opened/.test(e.message); }
  check('peti hanya sekali sehari', twice);

  console.log('10. Daftar anggota (0013)');
  const membersA = (await as(db, A, () => db.query(`select * from public.account_members_view('${A}')`))).rows;
  check('pemilik melihat dirinya dan pendamping dengan nama', membersA.length === 2 && membersA[0].role === 'owner' && membersA[0].full_name === 'Dinda', membersA);
  const membersByB = (await as(db, B, () => db.query(`select * from public.account_members_view('${A}')`))).rows;
  check('akun lain tidak bisa melihat anggota A', membersByB.length === 0, membersByB);

  console.log('11. Sesi kelas (0014)');
  const CLS = '30000000-0000-4000-8000-000000000001';
  await as(db, B, () => db.query(`insert into public.classrooms (id, account_id, name, age_range, est_students) values ('${CLS}', '${B}', 'TK B Melati', '5-6', 24)`));
  const runC = '30000000-0000-4000-8000-0000000000a1';
  const classCall = (uid, attendees = 21) => as(db, uid, () => db.query(
    `select public.complete_class_run($1, $2, $3, $4, $5, $6, null, 1, true, 4::smallint) as r`,
    [runC, CLS, CHEF_3, now.toISOString(), now.toISOString(), attendees]));
  const c1 = (await classCall(B)).rows[0].r;
  check('kelas dapat XP misi + foto + refleksi', c1.xp === 30 && c1.total_xp_after === 30, c1);
  const c2 = (await classCall(B)).rows[0].r;
  const clsXp = (await db.query(`select total_xp from public.classrooms where id = '${CLS}'`)).rows[0].total_xp;
  check('sesi kelas idempoten', JSON.stringify(c1) === JSON.stringify(c2) && clsXp === 30, { c2, clsXp });
  let notMine = false;
  try { await as(db, A, () => db.query(`select public.complete_class_run(gen_random_uuid(), '${CLS}', '${CHEF_3}', now(), now(), 5, null, 0, false)`)); } catch (e) { notMine = /forbidden/.test(e.message); }
  check('akun lain tidak bisa memakai kelas B', notMine);
  const logsForClass = (await db.query(`select count(*)::int n from public.mission_logs where run_id = '${runC}'`)).rows[0].n;
  check('sesi kelas tidak menulis data anak', logsForClass === 0, logsForClass);

  console.log('12. Langganan (0015)');
  let planBlocked = false;
  try { await as(db, B, () => db.query(`update public.parents set plan_expires_at = now() + interval '10 years' where id = '${B}'`)); } catch (e) { planBlocked = /plan_is_server_managed/.test(e.message); }
  check('klien tidak bisa mengubah masa paket sendiri', planBlocked);
  await as(db, B, () => db.query(`update public.parents set full_name = 'Lain Lagi' where id = '${B}'`));
  const bName = (await db.query(`select full_name, plan from public.parents where id = '${B}'`)).rows[0];
  check('kolom lain tetap bisa diubah klien', bName.full_name === 'Lain Lagi' && bName.plan === 'family', bName);
  const D = '00000000-0000-0000-0000-00000000000d';
  await db.exec(`insert into auth.users (id) values ('${D}')`);
  await as(db, D, () => db.query(`insert into public.parents (id, email, full_name, plan, plan_source) values ('${D}', 'd@contoh.id', 'D', 'family', 'legacy')`));
  const dPlan = (await db.query(`select plan, plan_source from public.parents where id = '${D}'`)).rows[0];
  check('akun baru dari klien selalu Gratis', dPlan.plan === 'free' && dPlan.plan_source === null, dPlan);
  let upgradeBlocked = false;
  try { await as(db, D, () => db.query(`update public.parents set plan = 'family' where id = '${D}'`)); } catch (e) { upgradeBlocked = /plan_is_server_managed/.test(e.message); }
  check('akun Gratis tidak bisa menaikkan paket sendiri', upgradeBlocked);
  await db.exec(`update public.parents set plan = 'family', plan_source = 'store', plan_expires_at = now() + interval '7 days' where id = '${B}'`);
  await db.exec(`insert into public.subscriptions (parent_id, platform, product_id, store_ref, status) values ('${B}', 'android', 'miro_plus_yearly', 'tok-b', 'trial')`);
  const subsByA = (await as(db, A, () => db.query(`select * from public.subscriptions`))).rows;
  const subsByB = (await as(db, B, () => db.query(`select * from public.subscriptions`))).rows;
  check('server bisa mengaktifkan paket; langganan hanya terlihat pemiliknya', subsByA.length === 0 && subsByB.length === 1, { subsByA, subsByB });
  let subWrite = false;
  try { await as(db, B, () => db.query(`insert into public.subscriptions (parent_id, platform, product_id, store_ref, status) values ('${B}', 'android', 'x', 'tok-fake', 'active')`)); } catch (e) { subWrite = /row-level security|permission denied/.test(e.message); }
  check('klien tidak bisa menulis langganan', subWrite);
  const legacyA = (await db.query(`select plan, plan_source from public.parents where id = '${A}'`)).rows[0];
  check('pengguna lama tetap Keluarga legacy', legacyA.plan === 'family' && legacyA.plan_source === 'legacy', legacyA);

  console.log('13. Peti mengakui jalur lama (0016)');
  let early = '';
  try { await as(db, B, () => db.query(`select public.open_daily_chest()`)); } catch (e) { early = e.message; }
  check('peti B ditolak sebelum ada misi + foto hari ini', /quests_not_done/.test(early), early);
  const legacyLog = (await db.query(`insert into public.mission_logs (child_id, role_id, mission_id, status, earned_xp, completed_at) values ('${BKID}', 'chef', '${CHEF_2}', 'replayed', 20, now()) returning id`)).rows[0].id;
  await db.exec(`insert into public.journals (mission_log_id, step_index, image_url) values ('${legacyLog}', 0, 'https://contoh/foto.jpg')`);
  const opened = (await as(db, B, () => db.query(`select public.open_daily_chest() as r`))).rows[0].r;
  check('misi diulang + foto lama hari ini membuka peti B', opened && (opened.fish > 0 || opened.freeze === true), opened);

  console.log(failures === 0 ? '\nSEMUA LULUS' : `\n${failures} GAGAL`);
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error('ERROR:', e.message);
  process.exit(2);
});
