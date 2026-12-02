// Chi tiết dự án (285) + tiền dự án (286): route gọi đúng hàm SQL; id sai → 404 trước khi gọi DB; lỗi quyền SQL → 403.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const duAn = require('../src/routes/duAn');

const ID = '10000000-0000-0000-0000-000000000001';

function chay(t, loi) {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), loi ? { error: loi } : { data: { deal: { id: ID }, the: [] } }) }; next(); });
  app.use('/d', duAn);
  const may = app.listen(0);
  t.after(() => may.close());
  return { goi, gui: (duong) => fetch(`http://127.0.0.1:${may.address().port}${duong}`) };
}

test('chi tiết dự án: gọi chi_tiet_du_an, id sai không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/d/${ID}`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { deal: { id: ID }, the: [] }]);
  assert.deepStrictEqual(goi, [['chi_tiet_du_an', { p_deal: ID }]]);
  assert.strictEqual((await gui('/d/abc')).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('chi tiết dự án: lỗi quyền của SQL → 403', async (t) => {
  const { gui } = chay(t, { code: '42501', message: 'Không có quyền xem dự án này' });
  const r = await gui(`/d/${ID}`);
  assert.deepStrictEqual([r.status, await r.json()], [403, { loi: 'Không có quyền xem dự án này' }]);
  // tiền: không có quyền xem tiền của deal → 403, không có số nào trong thân trả về
  const tien = await gui(`/d/${ID}/tien`);
  assert.deepStrictEqual([tien.status, Object.keys(await tien.json())], [403, ['loi']]);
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
