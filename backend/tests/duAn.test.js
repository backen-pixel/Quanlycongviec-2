// Chi tiết dự án (285) + tiền dự án (286): route gọi đúng hàm SQL; id sai → 404 trước khi gọi DB; lỗi quyền SQL → 403.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const duAn = require('../src/routes/duAn');

const ID = '10000000-0000-0000-0000-000000000001';

function chay(t, loi) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), loi ? { error: loi } : { data: { deal: { id: ID }, the: [] } }) }; next(); });
  app.use('/d', duAn);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  return { goi, gui: Object.assign((duong) => fetch(`${goc}${duong}`), { goc }) };
}

test('chi tiết dự án: gọi chi_tiet_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/d/${ID}`);
  // 606: kèm cờ còn phải thu (chỉ true khi hàm SQL trả đúng true)
  assert.deepStrictEqual([r.status, await r.json()], [200, { deal: { id: ID, con_phai_thu: false }, the: [] }]);
  assert.deepStrictEqual(goi, [['chi_tiet_du_an', { p_deal: ID }], ['con_phai_thu_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc')).status, 404);
  assert.strictEqual(goi.length, 2);
});

test('chi tiết dự án: lỗi quyền của SQL → 403', async (t) => {
  const { gui } = chay(t, { code: '42501', message: 'Không có quyền xem dự án này' });
  const r = await gui(`/d/${ID}`);
  const than = await r.json();   // định dạng lỗi {loi, ma}: chỉ so loi và mã HTTP
  assert.deepStrictEqual([r.status, than.loi], [403, 'Không có quyền xem dự án này']);
  // tiền: không có quyền xem tiền của deal → 403, không có số nào trong thân trả về
  const tien = await gui(`/d/${ID}/tien`);
  assert.deepStrictEqual([tien.status, Object.keys(await tien.json()).filter((k) => k !== 'ma')], [403, ['loi']]);   // {loi, ma}: ngoài mã lỗi không có số nào
});

test('tiền dự án: gọi tien_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/d/${ID}/tien`)).status, 200);
  assert.deepStrictEqual(goi, [['tien_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc/tien')).status, 404);
  assert.strictEqual((await gui(`/d/${ID}/tien/khac`)).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('giai đoạn dự án (403): gọi giai_doan_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/d/${ID}/giai-doan`)).status, 200);
  assert.deepStrictEqual(goi, [['giai_doan_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc/giai-doan')).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('bảng điều khiển dự án (450): gọi dieu_khien_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/d/${ID}/dieu-khien`)).status, 200);
  assert.deepStrictEqual(goi, [['dieu_khien_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc/dieu-khien')).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('điều kiện qua từng chặng (608): gọi dieu_kien_chang, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/d/${ID}/dieu-kien`)).status, 200);
  assert.deepStrictEqual(goi, [['dieu_kien_chang', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc/dieu-kien')).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('kho của đơn (610): gọi kho_cua_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/d/${ID}/kho`)).status, 200);
  assert.deepStrictEqual(goi, [['kho_cua_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc/kho')).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('cờ quyền + sổ quyết định / rủi ro (422): đọc, ghi gọi đúng hàm; dữ liệu sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  const ghi = (deal, body) => fetch(gui.goc + `/d/${deal}/so`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  assert.strictEqual((await gui(`/d/${ID}/quyen`)).status, 200);
  assert.strictEqual((await gui(`/d/${ID}/so`)).status, 200);
  assert.deepStrictEqual(goi, [['quyen_du_an', { p_deal: ID }], ['ds_nhat_ky_du_an', { p_deal: ID }]]);
  const r = await ghi(ID, { loai: 'rui_ro', noi_dung: '  Khách dời lắp  ' });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['ghi_nhat_ky_du_an', { p_deal: ID, p_loai: 'rui_ro', p_noi_dung: 'Khách dời lắp' }]);
  const truoc = goi.length;
  assert.strictEqual((await ghi(ID, { loai: 'khac', noi_dung: 'x' })).status, 400);
  assert.strictEqual((await ghi(ID, { loai: 'hop', noi_dung: '   ' })).status, 400);
  assert.strictEqual((await ghi(ID, { loai: 'hop', noi_dung: 'x', them: 1 })).status, 400);
  assert.strictEqual((await ghi('abc', { loai: 'hop', noi_dung: 'x' })).status, 404);
  assert.strictEqual(goi.length, truoc);
});
