// 591 (K12): khoá / mở khoá tài khoản cần HAI NGƯỜI. POST /nhan-vien/:id/khoa chỉ TẠO ĐỀ NGHỊ (202), duyệt / từ chối / huỷ / danh sách ở /de-nghi-khoa.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');

const ban = [];
require('../src/config/supabase').supabaseQuanTri = () => ({ auth: { admin: { updateUserById: async (id, p) => { ban.push([id, p]); return { error: null }; } } } });
const taiKhoan = require('../src/routes/nhanVienTaiKhoan');
const deNghi = require('../src/routes/deNghiKhoa');

const NV = '20000000-0000-0000-0000-000000063b01';
const AUTH = '00000000-0000-0000-0000-000000063b01';
const DN = '70000000-0000-0000-0000-000000063b01';

async function moMay(t, { rpc = async () => ({ data: null, error: null }), quyen = true } = {}) {
  const goi = [];
  ban.length = 0;
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = {
      rpc: async (ten, p) => { goi.push([ten, p]); return ten === 'co_the_quan_ly_tai_khoan' ? { data: quyen, error: null } : rpc(ten, p); },
      from: (bang) => {
        const q = {
          select: () => q, eq: () => q, in: () => q, order: () => q, limit: () => q,
          maybeSingle: async () => ({ data: { id: NV, email: 'a@t.local', auth_user_id: AUTH, trang_thai: 'dang_lam' }, error: null }),
          then: (ok) => ok(bang === 'nhan_vien'
            ? { data: [{ id: NV, ho_ten: 'Đích', ma_nv: 'NV1' }, { id: 'x', ho_ten: 'Người đề nghị', ma_nv: 'NV2' }], error: null }
            : { data: [{ id: DN, nhan_vien_id: NV, khoa: true, ly_do: 'lý do', nguoi_de_nghi: 'x', de_nghi_luc: 't', cong_ty_id: null }], error: null }),
        };
        return q;
      },
    };
    next();
  });
  app.use('/nv/:id', taiKhoan);
  app.use('/dn', deNghi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const post = (u, body) => fetch(url + u, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body ?? {}) });
  return { url, goi, post };
}

test('POST /khoa: tạo ĐỀ NGHỊ (202), KHÔNG khoá ngay, KHÔNG gọi dat_khoa_tai_khoan, KHÔNG cắt phiên Auth', async (t) => {
  const { goi, post } = await moMay(t, { rpc: async () => ({ data: DN, error: null }) });
  const r = await post(`/nv/${NV}/khoa`, { khoa: true, ly_do: 'Nghi ngờ lộ mật khẩu' });
  assert.strictEqual(r.status, 202);
  assert.deepStrictEqual(await r.json(), { ok: true, cho_duyet: true, de_nghi_id: DN, khoa: true });
  assert.deepStrictEqual(goi.at(-1), ['de_nghi_khoa_tai_khoan', { p_nv: NV, p_khoa: true, p_ly_do: 'Nghi ngờ lộ mật khẩu' }]);
  assert.ok(!goi.some(([ten]) => ten === 'dat_khoa_tai_khoan' || ten === 'khoa_khan_tai_khoan'));
  assert.strictEqual(ban.length, 0);
});

test('POST /khoa: thiếu lý do / lý do ngắn / khoa không phải boolean / khoá lạ / khẩn mà mở → 400, không gọi hàm SQL', async (t) => {
  const { goi, post } = await moMay(t);
  for (const body of [{ khoa: true }, { khoa: true, ly_do: 'ngắn' }, { khoa: 'true', ly_do: 'Lý do đủ dài' }, { khoa: true, ly_do: 'Lý do đủ dài', x: 1 },
    { khoa: false, ly_do: 'Lý do đủ dài', khan: true }]) {
    assert.strictEqual((await post(`/nv/${NV}/khoa`, body)).status, 400, JSON.stringify(body));
  }
  assert.strictEqual(goi.length, 0);
});

test('POST /khoa: không quản lý được tài khoản đích → 403; hàm SQL báo 42501 → 403', async (t) => {
  const a = await moMay(t, { quyen: false });
  assert.strictEqual((await a.post(`/nv/${NV}/khoa`, { khoa: true, ly_do: 'Lý do đủ dài' })).status, 403);
  const b = await moMay(t, { rpc: async () => ({ data: null, error: { code: '42501', message: 'Không có quyền đề nghị' } }) });
  assert.strictEqual((await b.post(`/nv/${NV}/khoa`, { khoa: true, ly_do: 'Lý do đủ dài' })).status, 403);
});

test('POST /khoa {khan:true}: quản trị HST khoá khẩn cấp → gọi khoa_khan_tai_khoan và cắt phiên Auth', async (t) => {
  const { goi, post } = await moMay(t);
  const r = await post(`/nv/${NV}/khoa`, { khoa: true, khan: true, ly_do: 'Tài khoản bị chiếm' });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { ok: true, bi_khoa: true, khan: true });
  assert.deepStrictEqual(goi.at(-1), ['khoa_khan_tai_khoan', { p_nv: NV, p_ly_do: 'Tài khoản bị chiếm' }]);
  assert.deepStrictEqual(ban, [[AUTH, { ban_duration: '876000h' }]]);
});

test('POST /de-nghi-khoa/:id/duyet: gọi duyet_khoa_tai_khoan; đồng ý khoá → cắt phiên, đồng ý mở → bỏ cắt', async (t) => {
  const khoa = await moMay(t, { rpc: async () => ({ data: { nhan_vien_id: NV, khoa: true, trang_thai: 'da_duyet' }, error: null }) });
  const r = await khoa.post(`/dn/${DN}/duyet`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { ok: true, trang_thai: 'da_duyet', bi_khoa: true });
  assert.deepStrictEqual(khoa.goi.at(-1), ['duyet_khoa_tai_khoan', { p_de_nghi: DN, p_dong_y: true }]);
  assert.deepStrictEqual(ban, [[AUTH, { ban_duration: '876000h' }]]);
  const mo = await moMay(t, { rpc: async () => ({ data: { nhan_vien_id: NV, khoa: false, trang_thai: 'da_duyet' }, error: null }) });
  await mo.post(`/dn/${DN}/duyet`);
  assert.deepStrictEqual(ban, [[AUTH, { ban_duration: 'none' }]]);
});

test('POST /de-nghi-khoa/:id/duyet: tự duyệt (42501) → 403 và KHÔNG cắt phiên; id rác → 404', async (t) => {
  const { post } = await moMay(t, { rpc: async () => ({ data: null, error: { code: '42501', message: 'Không tự duyệt đề nghị khoá của chính mình' } }) });
  const r = await post(`/dn/${DN}/duyet`);
  assert.strictEqual(r.status, 403);
  assert.match((await r.json()).loi, /Không tự duyệt/);
  assert.strictEqual(ban.length, 0);
  assert.strictEqual((await post('/dn/rac/duyet')).status, 404);
});

test('POST /de-nghi-khoa/:id/tu-choi: p_dong_y=false, không cắt phiên; /huy gọi huy_de_nghi_khoa_tai_khoan', async (t) => {
  const { goi, post } = await moMay(t, { rpc: async () => ({ data: { nhan_vien_id: NV, khoa: true, trang_thai: 'tu_choi' }, error: null }) });
  const r = await post(`/dn/${DN}/tu-choi`);
  assert.deepStrictEqual(await r.json(), { ok: true, trang_thai: 'tu_choi' });
  assert.deepStrictEqual(goi.at(-1), ['duyet_khoa_tai_khoan', { p_de_nghi: DN, p_dong_y: false }]);
  assert.strictEqual(ban.length, 0);
  await post(`/dn/${DN}/huy`);
  assert.deepStrictEqual(goi.at(-1), ['huy_de_nghi_khoa_tai_khoan', { p_de_nghi: DN }]);
});

test('GET /de-nghi-khoa: trả đề nghị đang chờ kèm tên người đích / người đề nghị', async (t) => {
  const { url } = await moMay(t);
  const r = await fetch(`${url}/dn`);
  assert.strictEqual(r.status, 200);
  const [d] = await r.json();
  assert.strictEqual(d.id, DN);
  assert.deepStrictEqual(d.nguoi_dich, { ho_ten: 'Đích', ma_nv: 'NV1' });
  assert.strictEqual(d.nguoi_de_nghi_ten, 'Người đề nghị');
});
