// Chèn mã ở ô đăng nhập và ô tìm kiếm: chuỗi độc không được thêm điều kiện lọc PostgREST, không làm sập route.
// Dùng client supabase-js thật với fetch giả để đọc đúng URL gửi xuống PostgREST.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const { createClient } = require('@supabase/supabase-js');

const CT = '10000000-0000-0000-0000-000000000001';
const DOC = [
  'a),cong_ty_id.neq.x,(b', 'x%,id.not.is.null', "' OR 1=1 --", '"a",b', '")', 'a.or(id.gt.0)', '*', '{a,b}', 'a\\,b',
  'ho_ten.ilike.*,cong_ty_id.not.is.null', '%00', 'a&cong_ty_id=neq.x', 'a\n,b', '; drop table nhan_vien;--',
];

// Tách or=(...) như PostgREST: dấu phẩy ở mức ngoài cùng; "..." chỉ là một khối khi giá trị MỞ ĐẦU bằng " (ngay sau dấu chấm),
// còn " giữa giá trị là chữ thường (pLogicSingleVal trong PostgREST).
function tachOr(s) {
  assert.ok(s.startsWith('(') && s.endsWith(')'), `or phải nằm trong ngoặc: ${s}`);
  const ra = []; let cu = ''; let sau = 0; let nhay = false;
  for (const c of s.slice(1, -1)) {
    if (c === '"' && (nhay || cu.endsWith('.'))) nhay = !nhay;
    if (!nhay && c === '(') sau++;
    if (!nhay && c === ')') sau--;
    if (!nhay && sau === 0 && c === ',') { ra.push(cu); cu = ''; } else cu += c;
    assert.ok(sau >= 0, `ngoặc đóng thừa: ${s}`);
  }
  ra.push(cu);
  return ra;
}

function dbGia() {
  const url = [];
  const fetch = async (u) => {
    url.push(new URL(String(u)));
    return new Response('[]', { status: 200, headers: { 'Content-Type': 'application/json', 'Content-Range': '0-0/0' } });
  };
  return { url, db: createClient('http://127.0.0.1:9', 'khoa-gia', { global: { fetch }, auth: { persistSession: false } }) };
}

function moRoute(t, router, db) {
  const app = express();
  app.use((req, _r, next) => { req.db = db; next(); });
  app.use('/', router);
  const may = app.listen(0);
  t.after(() => may.close());
  return (duong) => fetch(`http://127.0.0.1:${may.address().port}${duong}`);
}

const COT_NV = /^(ho_ten|ma_nv|email|so_dien_thoai)\.ilike\./;

test('tìm nhân viên: chuỗi độc vẫn đúng 4 điều kiện ilike, không thêm cột/toán tử', async (t) => {
  const { url, db } = dbGia();
  const get = moRoute(t, require('../src/routes/nhanVien'), db);
  for (const q of DOC) {
    url.length = 0;
    const r = await get(`/?cong_ty_id=${CT}&q=${encodeURIComponent(q)}`);
    assert.ok([200, 400].includes(r.status), `${JSON.stringify(q)} → ${r.status}`);
    if (r.status !== 200) continue;
    const ds = url.filter((u) => u.searchParams.has('or'));
    assert.strictEqual(ds.length, 1, JSON.stringify(q));
    const u = ds[0];
    const dk = tachOr(u.searchParams.get('or'));
    assert.strictEqual(dk.length, 4, `${JSON.stringify(q)} → ${u.searchParams.get('or')}`);
    for (const d of dk) assert.match(d, COT_NV, `${JSON.stringify(q)} → ${d}`);
    assert.strictEqual(u.searchParams.get('cong_ty_id'), `eq.${CT}`, 'lọc công ty không bị đổi');
    assert.deepStrictEqual(u.searchParams.getAll('cong_ty_id').length, 1, 'không chèn thêm tham số cong_ty_id');
  }
});

test('tìm thẻ /ban-ghi/tim: chuỗi độc chỉ ra điều kiện tieu_de.ilike / so.eq', async (t) => {
  const { url, db } = dbGia();
  const get = moRoute(t, require('../src/routes/banGhi'), db);
  for (const q of [...DOC, '0903 114 863', '#12']) {
    url.length = 0;
    const r = await get(`/tim?module=crm&q=${encodeURIComponent(q)}`);
    assert.ok([200, 400].includes(r.status), `${JSON.stringify(q)} → ${r.status}`);
    const ds = url.filter((u) => u.searchParams.has('or'));
    if (!ds.length) continue; // từ khoá rỗng sau khi làm sạch → trả [] không gọi CSDL
    const dk = tachOr(ds[0].searchParams.get('or'));
    assert.ok(dk.length >= 1 && dk.length <= 3, `${JSON.stringify(q)} → ${dk}`);
    for (const d of dk) assert.match(d, /^(tieu_de\.ilike\.\*|so\.eq\.\d+$)/, `${JSON.stringify(q)} → ${d}`);
    assert.strictEqual(ds[0].searchParams.get('module.ma'), 'eq.crm');
  }
  assert.strictEqual((await get('/tim?module=crm);drop&q=a')).status, 400, 'mã module lạ bị chặn');
});

test('trợ lý AI tim_nhan_vien / tim_viec: chuỗi độc không thêm điều kiện', async () => {
  const { THEO_TEN } = require('../src/ai/congCu');
  for (const q of DOC) {
    const { url, db } = dbGia();
    const ctx = { db, congTyId: CT, toi: CT };
    await THEO_TEN.tim_nhan_vien.chay(ctx, { tu_khoa: q }).catch(() => {});
    const u = url.find((x) => x.searchParams.has('or'));
    if (u) {
      const dk = tachOr(u.searchParams.get('or'));
      assert.strictEqual(dk.length, 3, `${JSON.stringify(q)} → ${u.searchParams.get('or')}`);
      for (const d of dk) assert.match(d, /^(ho_ten|ma_nv|email)\.ilike\./);
      assert.strictEqual(u.searchParams.get('cong_ty_id'), `eq.${CT}`);
    }
    url.length = 0;
    await THEO_TEN.tim_viec.chay(ctx, { tu_khoa: q }).catch(() => {});
    for (const x of url) {
      assert.ok(!x.searchParams.has('or'), 'tim_viec không dùng or');
      assert.strictEqual(x.searchParams.getAll('cong_ty_id').length <= 1, true);
      const v = x.searchParams.get('tieu_de');
      if (v) assert.match(v, /^ilike\./);
    }
  }
});

test('đăng nhập: chuỗi độc ở email/mật khẩu → 400/401, mật khẩu gửi nguyên văn trong JSON, không 500', async (t) => {
  process.env.SUPABASE_SECRET_KEY ||= 'khoa-gia-quan-tri';
  const goc = global.fetch;
  const guiAuth = [];
  global.fetch = async (u, o) => {
    const s = String(u);
    if (s.includes('/api/auth/')) return goc(u, o);
    if (s.includes('/auth/v1/token')) {
      guiAuth.push(JSON.parse(o.body));
      return new Response(JSON.stringify({ code: 400, error_code: 'invalid_credentials', msg: 'Invalid login credentials' }), { status: 400, headers: { 'Content-Type': 'application/json' } });
    }
    return new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } });
  };
  t.after(() => { global.fetch = goc; });
  const app = express();
  app.use(express.json());
  app.use('/api/auth', require('../src/routes/auth'));
  const may = app.listen(0);
  t.after(() => may.close());
  const goc_url = `http://127.0.0.1:${may.address().port}/api/auth`;
  const post = (body) => goc(`${goc_url}/dang-nhap`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });

  for (const x of DOC) {
    const r1 = await post({ email: `admin'--@x.vn${x}`, password: 'a' });
    assert.ok([400, 401].includes(r1.status), `email ${JSON.stringify(x)} → ${r1.status}`);
    const r2 = await post({ email: 'a@x.vn', password: x });
    assert.strictEqual(r2.status, 401, `mật khẩu ${JSON.stringify(x)} → ${r2.status}`);
    assert.strictEqual(guiAuth.at(-1).password, x, 'mật khẩu đi nguyên văn, không ghép chuỗi');
    assert.deepStrictEqual(await r2.json(), { loi: 'Email hoặc mật khẩu không đúng' });
  }
  for (const body of [{ email: { $ne: null }, password: 'a' }, { email: 'a@x.vn', password: { $gt: '' } }, { email: ['a@x.vn'], password: 'a' }]) {
    assert.strictEqual((await post(body)).status, 400, `kiểu lạ ${JSON.stringify(body)} bị chặn`);
  }
  const km = await (await goc(`${goc_url}/kiem-ma?ma=${encodeURIComponent("a%' or 1=1--")}`)).json();
  assert.strictEqual(km.hop_le, false, 'mã workspace có ký tự lạ bị chặn trước khi chạm CSDL');
});
