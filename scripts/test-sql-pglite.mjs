#!/usr/bin/env node
// Chạy test SQL của database/tests/*.test.sql bằng PGlite (Postgres WASM, trong bộ nhớ) — KHÔNG cần Postgres / Docker,
// KHÔNG chạm CSDL thật. Dựng lớp giả Supabase tối thiểu, áp database/NNN_*.sql theo thứ tự, rồi chạy từng file test.
//
// Cài PGlite ở thư mục RIÊNG ngoài repo (không thêm vào package.json):
//   mkdir <thu-muc> && cd <thu-muc> && npm init -y && npm i @electric-sql/pglite
// Chạy:
//   PGLITE_DIR=<thu-muc> node scripts/test-sql-pglite.mjs [tuỳ chọn]
//
// Tuỳ chọn:
//   --pglite <thu-muc>   thay cho biến môi trường PGLITE_DIR (thư mục chứa node_modules/@electric-sql/pglite)
//   --max <NNN>          chỉ áp migration có số <= NNN            (vd. --max 047 = trạng thái trước migration 048)
//   --skip <NNN,NNN>     bỏ qua các migration này
//   --tests <a,b,...>    chỉ chạy test có tên chứa chuỗi (vd. 001,008,048); mặc định chạy tất cả database/tests/*.test.sql
//   --fresh              mỗi file test chạy trên một PGlite mới (chậm hơn, cô lập tuyệt đối); mặc định dùng chung 1 bản
//                        đã áp migration, mỗi test tự ROLLBACK, test lỗi thì script ROLLBACK giúp
//   --list               chỉ in danh sách migration / test sẽ chạy
// Mã thoát: 0 nếu mọi test được chọn đạt; 1 nếu có test lỗi hoặc migration lỗi.
//
// Lớp giả Supabase (chỉ đúng thứ migration đòi):
//   roles anon / authenticated / service_role / authenticator; schema auth (users, uid(), role(), jwt() đọc request.jwt.claims),
//   extensions (pgcrypto), realtime (messages + send()), storage (buckets, objects, foldername(), filename()),
//   quyền mặc định trong public: CHỈ service_role được cấp hết (anon / authenticated không — migration grant tường minh;
//   test 001 / 009 đòi client không chạm được bảng không grant).
//   Dòng meta-command của psql (dòng bắt đầu bằng dấu gạch chéo ngược, vd. echo) trong file test bị bỏ khi chạy.
// Không giả được (bỏ qua, có ghi chú): `alter role authenticator set pgrst.db_pre_request` (026) chạy được nhưng
//   không có PostgREST nên hook kiem_token_ung_dung không tự chạy trước mỗi lệnh; Realtime thật / Storage thật không có.

import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const goc = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (ten) => { const i = process.argv.indexOf(ten); return i >= 0 ? process.argv[i + 1] : undefined; };
const co = (ten) => process.argv.includes(ten);

const thuMucPglite = arg('--pglite') || process.env.PGLITE_DIR;
if (!thuMucPglite) {
  console.error('Thiếu đường dẫn PGlite: đặt PGLITE_DIR hoặc --pglite <thư mục có node_modules/@electric-sql/pglite>');
  process.exit(2);
}
const req = createRequire(path.join(path.resolve(thuMucPglite), 'x.js'));
const { PGlite } = req('@electric-sql/pglite');
const { pgcrypto } = req('@electric-sql/pglite/contrib/pgcrypto');

const max = arg('--max');
const bo = new Set((arg('--skip') || '').split(',').filter(Boolean));
const chon = (arg('--tests') || '').split(',').filter(Boolean);

const migrations = fs.readdirSync(path.join(goc, 'database')).filter((f) => /^\d{3}_.*\.sql$/.test(f) && !f.endsWith('_rollback.sql')).sort()
  .filter((f) => (!max || f.slice(0, 3) <= max) && !bo.has(f.slice(0, 3)));
// Chế độ --chuoi-lui: áp đủ migration → chạy lần lượt các file lui (369 rồi 359) → chỉ chạy test có dòng đầu "-- CHUOI-LUI" (kiểm trạng thái SAU khi lui).
// Chế độ thường: bỏ qua test CHUOI-LUI.
const chuoiLui = co('--chuoi-lui');
const laTestLui = (f) => /^-- CHUOI-LUI/.test(fs.readFileSync(path.join(goc, 'database', 'tests', f), 'utf8'));
const FILE_LUI = ['369_noi_pr22_nam_ham_rollback.sql', '359_nhat_ky_khong_xoa_rollback.sql'];
const tests = fs.readdirSync(path.join(goc, 'database', 'tests')).filter((f) => f.endsWith('.test.sql')).sort()
  .filter((f) => !chon.length || chon.some((c) => f.includes(c)))
  .filter((f) => (chuoiLui ? laTestLui(f) : !laTestLui(f)));

// --chuoi-lui chỉ áp chuỗi lui lên CSDL dùng chung; --fresh dựng CSDL mới cho từng test (chưa lui) → từ chối tổ hợp thay vì báo đỏ vô lý.
if (chuoiLui && co('--fresh')) { console.error('LỖI: --chuoi-lui không dùng chung với --fresh (CSDL mới chưa được lui). Bỏ --fresh.'); process.exit(2); }
// --tests không khớp file test nào (sau khi lọc theo chế độ) → thoát mã khác 0, không báo "0 test" như thành công.
if (chon.length && tests.length === 0 && !co('--list')) { console.error('LỖI: --tests ' + chon.join(',') + ' không khớp file test nào' + (chuoiLui ? ' (chế độ --chuoi-lui chỉ chạy test có dòng đầu "-- CHUOI-LUI")' : '') + '.'); process.exit(2); }

if (co('--list')) { console.log('MIGRATION:', migrations.join(' ')); console.log('TEST:', tests.join(' ')); process.exit(0); }

const LOP_GIA_SUPABASE = `
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create role authenticator noinherit login;
grant anon, authenticated, service_role to authenticator;
create schema extensions; create extension pgcrypto schema extensions;
create schema auth;
create table auth.users (id uuid primary key default gen_random_uuid(), email text, encrypted_password text,
  raw_user_meta_data jsonb, created_at timestamptz default now());
create function auth.uid() returns uuid language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim.sub', true), ''),
                  (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'))::uuid $$;
create function auth.role() returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim.role', true), ''),
                  (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role'))::text $$;
create function auth.jwt() returns jsonb language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claim', true), ''),
                  nullif(current_setting('request.jwt.claims', true), ''))::jsonb $$;
create schema realtime;
create table realtime.messages (id uuid primary key default gen_random_uuid(), topic text not null, extension text not null default 'broadcast',
  event text, payload jsonb, private boolean default false, inserted_at timestamptz not null default now());
alter table realtime.messages enable row level security;
create function realtime.send(payload jsonb, event text, topic text, private boolean default true) returns void
language sql security definer as $$
  insert into realtime.messages (topic, extension, event, payload, private) values (topic, 'broadcast', event, payload, private) $$;
create schema storage;
create table storage.buckets (id text primary key, name text not null, public boolean default false, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets(id), name text,
  owner uuid, owner_id text, metadata jsonb, created_at timestamptz default now());
alter table storage.objects enable row level security;
create function storage.foldername(name text) returns text[] language sql immutable as $$
  select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1] $$;
create function storage.filename(name text) returns text language sql immutable as $$
  select (string_to_array(name, '/'))[array_length(string_to_array(name, '/'), 1)] $$;
grant usage on schema auth, extensions, realtime, storage, public to anon, authenticated, service_role;
grant execute on all functions in schema auth, extensions, realtime, storage to anon, authenticated, service_role;
grant select on all tables in schema realtime, storage to authenticated;
-- như Supabase thật: authenticated được ghi storage.objects, RLS của từng bucket mới là chỗ chặn (060 kiểm RLS kho tệp thẻ)
grant insert, update, delete on storage.objects to authenticated;
grant insert on realtime.messages to authenticated;
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant all on sequences to service_role;
alter default privileges in schema public grant all on functions to service_role;
`;

const doc = (f) => fs.readFileSync(f, 'utf8').split(/\r?\n/).filter((l) => !l.startsWith(String.fromCharCode(92))).join('\n');
const ngan = (e) => String(e.message || e).split('\n')[0].slice(0, 300);

async function dungDb() {
  const db = new PGlite({ extensions: { pgcrypto } });
  await db.waitReady;
  await db.exec(LOP_GIA_SUPABASE);
  const loi = [];
  for (const m of migrations) {
    try { await db.exec(doc(path.join(goc, 'database', m))); }
    catch (e) { loi.push(`${m}: ${ngan(e)}`); try { await db.exec('rollback'); } catch { /* không có giao dịch */ } }
  }
  return { db, loi };
}

async function chayTest(db, f) {
  try { await db.exec(doc(path.join(goc, 'database', 'tests', f))); return null; }
  catch (e) { try { await db.exec('rollback'); } catch { /* đã kết thúc */ } return ngan(e); }
}

const t0 = Date.now();
let chung = await dungDb();
console.log(`Áp ${migrations.length} migration (${migrations[0]?.slice(0, 3)}…${migrations.at(-1)?.slice(0, 3)}) trong PGlite: ${chung.loi.length} lỗi`);
chung.loi.forEach((l) => console.log('  MIGRATION LỖI  ' + l));
if (chuoiLui) {
  for (const fl of FILE_LUI) {
    try { await chung.db.exec(doc(path.join(goc, 'database', fl))); console.log('  LUI  ' + fl); }
    catch (e) { console.log('  LUI LỖI  ' + fl + ': ' + ngan(e)); try { await chung.db.exec('rollback'); } catch { /* không có giao dịch */ } chung.loi.push('lui ' + fl); }
  }
}

let dat = 0; const hong = []; const xfail = [];
for (const f of tests) {
  const nguon = co('--fresh') ? await dungDb() : chung;
  const loi = await chayTest(nguon.db, f);
  // Test expected-failure: dòng đầu "-- XFAIL[<mẫu regex của thông điệp lỗi>]: <lý do>" — CHỈ lỗi khớp mẫu mới là đúng kỳ vọng (chờ chủ hàm sửa), không tính đỏ;
  // lỗi KHÁC (vd hàm thiếu do migration hỏng) vẫn đỏ; hết lỗi (XPASS) cũng đỏ để bỏ dấu.
  const dong1 = fs.readFileSync(path.join(goc, 'database', 'tests', f), 'utf8').split(/\r?\n/, 1)[0];
  const xf = dong1.match(/^-- XFAIL\[(.+)\]:(.*)$/);
  if (dong1.startsWith('-- XFAIL') && !xf) { hong.push(f); console.log(`  FAIL  ${f}\n        XFAIL phải ghi mẫu lỗi: -- XFAIL[mẫu]: lý do`); }
  else if (xf) {
    if (loi && new RegExp(xf[1]).test(loi)) { xfail.push(f); console.log(`  xfail ${f}  (chờ:${xf[2].trim()})\n        ${loi}`); }
    else if (loi) { hong.push(f); console.log(`  FAIL  ${f}\n        XFAIL nhận sai lỗi (mong đợi /${xf[1]}/): ${loi}`); }
    else { hong.push(f); console.log(`  FAIL  ${f}\n        XPASS: test expected-failure đã đạt — bỏ dấu XFAIL`); }
  } else
  if (loi) { hong.push(f); console.log(`  FAIL  ${f}\n        ${loi}`); } else { dat++; console.log(`  pass  ${f}`); }
  if (co('--fresh')) await nguon.db.close();
}
console.log(`\nKẾT QUẢ: ${dat} đạt / ${hong.length} lỗi / ${xfail.length} xfail (chờ chủ hàm) / ${tests.length} test; ${chung.loi.length} migration lỗi; ${((Date.now() - t0) / 1000).toFixed(1)}s`);
process.exit(hong.length || chung.loi.length ? 1 : 0);
