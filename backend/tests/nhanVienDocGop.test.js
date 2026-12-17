// 626: GET /api/nhan-vien và GET /api/to-chuc/cay đọc gộp — mỗi API một lần gọi hàm thay cho 6–7 câu song song.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');

const CT = '10000000-0000-0000-0000-000000000001';

// db giả: rpc theo hàm; from(bảng) trả chuỗi gọi được mọi phương thức, await ra dữ liệu của bảng
async function moMay(t, rpc, bang = {}) {
  const goi = [];
  const chuoi = (ten) => new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok(bang[ten] || { data: [] }) : () => chuoi(ten)) });
  const db = { rpc: (ten, tham) => { goi.push([ten, tham]); return Promise.resolve(rpc(ten, tham)); }, from: (ten) => { goi.push(['from', ten]); return chuoi(ten); } };
  const app = express();
  app.use((req, _res, next) => { req.db = db; next(); });
  app.use('/api/nhan-vien', require('../src/routes/nhanVien'));
  app.use('/api/to-chuc', require('../src/routes/toChuc'));
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}/api`, goi };
}

test('626: danh sách nhân viên — 1 câu danh sách + 1 lần gọi thong_ke_nhan_vien, dang_lam = chính thức + thử việc', async (t) => {
  const tk = { chinh_thuc: 26, thu_viec: 3, nghi_viec: 2, chua_tai_khoan: 24, bi_khoa: 1, nghi_nam_nay: 2 };
  const { url, goi } = await moMay(t, () => ({ data: tk }), { v_nhan_vien: { data: [{ id: 'a' }], count: 29 } });
  const r = await fetch(`${url}/nhan-vien?cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { du_lieu: [{ id: 'a' }], tong: 29, trang: 1, so_dong: 20, thong_ke: { ...tk, dang_lam: 29 } });
  assert.deepStrictEqual(goi, [['from', 'v_nhan_vien'], ['thong_ke_nhan_vien', { p_cong_ty: CT, p_dau_nam: `${new Date().getFullYear()}-01-01` }]]);
});

test('626: danh sách nhân viên — hàm thống kê lỗi thì không trả 200', async (t) => {
  const { url } = await moMay(t, () => ({ data: null, error: { code: '42501', message: 'permission denied' } }), { v_nhan_vien: { data: [], count: 0 } });
  assert.notStrictEqual((await fetch(`${url}/nhan-vien?cong_ty_id=${CT}`)).status, 200);
});

test('626: cây tổ chức — 1 lần gọi cay_to_chuc, đếm người theo nút, bỏ chuc_danh_id khỏi danh sách người', async (t) => {
  const cay = { he_sinh_thai: [{ id: 'h' }], cong_ty: [{ id: 'c' }], phong_ban: [{ id: 'p' }], khu_vuc: [], chuc_danh: [{ id: 'd' }],
    nguoi: [{ id: 1, ho_ten: 'A', cong_ty_id: 'c', phong_ban_id: 'p', khu_vuc_id: null, chuc_danh_id: 'd', vai_tro: 'nhan_vien', quan_ly_id: null },
      { id: 2, ho_ten: 'B', cong_ty_id: 'c', phong_ban_id: null, khu_vuc_id: null, chuc_danh_id: null, vai_tro: 'nhan_vien', quan_ly_id: 1 }],
    quan_tri_hst: [{ he_sinh_thai_id: 'h', nhan_vien_id: 1, ho_ten: 'A' }] };
  const { url, goi } = await moMay(t, () => ({ data: cay }));
  const r = await fetch(`${url}/to-chuc/cay`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { ...cay, so_nguoi: { c: 2, p: 1, d: 1 }, da_cat: false,
    nguoi: cay.nguoi.map(({ chuc_danh_id: _, ...n }) => n) });
  assert.deepStrictEqual(goi, [['cay_to_chuc', { p_tran_nguoi: 5001 }]]);
});

test('626: cây tổ chức — vượt trần 5000 người thì cắt và báo da_cat', async (t) => {
  const nguoi = Array.from({ length: 5001 }, (_, i) => ({ id: i, cong_ty_id: 'c' }));
  const { url } = await moMay(t, () => ({ data: { he_sinh_thai: [], cong_ty: [], phong_ban: [], khu_vuc: [], chuc_danh: [], nguoi, quan_tri_hst: [] } }));
  const d = await (await fetch(`${url}/to-chuc/cay`)).json();
  assert.strictEqual(d.da_cat, true);
  assert.strictEqual(d.nguoi.length, 5000);
  assert.strictEqual(d.so_nguoi.c, 5000);
});
