// Khách hàng (070–072): tham số gửi RPC đúng, /tim, /sdt-chan không bị bắt nhầm thành /:id, dữ liệu sai → 400, không thấy → 404.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const khachHang = require('../src/routes/khachHang');

const CT = '10000000-0000-0000-0000-000000000001';
const KH = '40000000-0000-0000-0000-000000000004';
const KH2 = '40000000-0000-0000-0000-000000000005';
const BG = '50000000-0000-0000-0000-000000000006';

function chay(t, traVe = () => ({ data: null })) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    const bang = (ten) => {
      const q = { select: () => q, eq: () => q, order: () => q, limit: async () => ({ data: [{ bang: ten }] }), maybeSingle: async () => ({ data: { cong_ty_id: CT } }) };
      return q;
    };
    req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return traVe(ten, p); }, from: bang };
    next();
  });
  app.use('/k', khachHang);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/k`;
  const gui = (duong, phuongThuc = 'GET', than) => fetch(url + duong, { method: phuongThuc, headers: { 'content-type': 'application/json' }, body: than && JSON.stringify(than) });
  return { goi, gui };
}

test('GET /: lọc + phân trang gửi ds_doi_tac; thiếu công ty → 400', async (t) => {
  const { goi, gui } = chay(t, () => ({ data: { tong: 0, ds: [] } }));
  const r = await gui(`/?cong_ty_id=${CT}&tim=nam&the=co&trung=1&trang=3`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { tong: 0, ds: [], co: 50 });
  assert.deepStrictEqual(goi.at(-1), ['ds_doi_tac', { p_cong_ty: CT, p_tim: 'nam', p_loc: { the: 'co', trung: true }, p_tu: 100, p_so: 50 }]);
  assert.strictEqual((await gui('/')).status, 400);
  assert.strictEqual((await gui(`/?cong_ty_id=${CT}&the=khac`)).status, 400);
});

test('GET /tim và /sdt-chan không bị bắt thành /:id', async (t) => {
  const { goi, gui } = chay(t, () => ({ data: [] }));
  assert.strictEqual((await gui(`/tim?cong_ty_id=${CT}&q=09`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['tim_doi_tac', { p_cong_ty: CT, p_tu_khoa: '09' }]);
  const r = await gui(`/sdt-chan?he_sinh_thai_id=${CT}`);
  assert.deepStrictEqual(await r.json(), [{ bang: 'sdt_chan' }]);
});

test('GET /:id: null → 404; id rác → 404', async (t) => {
  const { gui } = chay(t, () => ({ data: null }));
  assert.strictEqual((await gui(`/${KH}`)).status, 404);
  assert.strictEqual((await gui('/abc')).status, 404);
});

test('POST /: tạo rồi gắn thẻ; thiếu tên → 400', async (t) => {
  const { goi, gui } = chay(t, (ten) => ({ data: ten === 'luu_doi_tac' ? KH : null }));
  const r = await gui('/', 'POST', { cong_ty_id: CT, ten: 'Anh Nam', sdt: '0903', ban_ghi_id: BG });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi, [['luu_doi_tac', { p_cong_ty: CT, p_id: null, p_du_lieu: { ten: 'Anh Nam', sdt: '0903' } }],
    ['gan_doi_tac', { p_ban_ghi: BG, p_doi_tac: KH }]]);
  assert.strictEqual((await gui('/', 'POST', { cong_ty_id: CT, ten: ' ' })).status, 400);
});

test('PATCH /:id lấy công ty của khách; PUT /gan; POST /:id/gop; lỗi quyền → 403', async (t) => {
  const { goi, gui } = chay(t, (ten) => (ten === 'gop_doi_tac' ? { error: { code: '42501', message: 'Khách "X" có thẻ bạn không được sửa — nhờ quản lý gộp' } } : { data: null }));
  assert.strictEqual((await gui(`/${KH}`, 'PATCH', { email: '' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_doi_tac', { p_cong_ty: CT, p_id: KH, p_du_lieu: { email: null } }]);
  assert.strictEqual((await gui(`/${KH}`, 'PATCH', {})).status, 400);
  assert.strictEqual((await gui('/gan', 'PUT', { ban_ghi_id: BG, doi_tac_id: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['gan_doi_tac', { p_ban_ghi: BG, p_doi_tac: null }]);
  assert.strictEqual((await gui(`/${KH}/gop`, 'POST', { bo: [] })).status, 400);
  const r = await gui(`/${KH}/gop`, 'POST', { bo: [KH2] });
  assert.strictEqual(r.status, 403);
  assert.match((await r.json()).loi, /nhờ quản lý gộp/);
  assert.deepStrictEqual(goi.at(-1), ['gop_doi_tac', { p_giu: KH, p_bo: [KH2] }]);
});

test('MST khách: PATCH nhận MST / tên công ty, "" → null, sai dạng → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/${KH}`, 'PATCH', { ma_so_thue: '0312345678-001', ten_cong_ty: 'Công ty D' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_doi_tac', { p_cong_ty: CT, p_id: KH, p_du_lieu: { ma_so_thue: '0312345678-001', ten_cong_ty: 'Công ty D' } }]);
  await gui(`/${KH}`, 'PATCH', { ma_so_thue: '' });
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { ma_so_thue: null });
  for (const sai of ['12AB', '031234567', '0312345678-1']) assert.strictEqual((await gui(`/${KH}`, 'PATCH', { ma_so_thue: sai })).status, 400, sai);
});

test('GET /:id/chung-tu gọi chung_tu_doi_tac; null → 404; lỗi quyền → 403', async (t) => {
  const { goi, gui } = chay(t, () => ({ data: { xem_tien: false } }));
  const r = await gui(`/${KH}/chung-tu`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { xem_tien: false }]);
  assert.deepStrictEqual(goi.at(-1), ['chung_tu_doi_tac', { p_doi_tac: KH }]);
  assert.strictEqual((await gui('/abc/chung-tu')).status, 404);
  const { gui: gui2 } = chay(t, () => ({ data: null }));
  assert.strictEqual((await gui2(`/${KH}/chung-tu`)).status, 404);
});

test('POST /sdt-chan, DELETE /sdt-chan/:id', async (t) => {
  const { goi, gui } = chay(t, () => ({ data: KH }));
  assert.strictEqual((await gui('/sdt-chan', 'POST', { he_sinh_thai_id: CT, sdt: '0903123456' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['chan_sdt', { p_hst: CT, p_sdt: '0903123456', p_ghi_chu: null }]);
  assert.strictEqual((await gui('/sdt-chan', 'POST', { he_sinh_thai_id: CT, sdt: '12' })).status, 400);
  assert.strictEqual((await gui(`/sdt-chan/${KH}`, 'DELETE')).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['bo_chan_sdt', { p_id: KH }]);
});
