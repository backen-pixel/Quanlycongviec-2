// Mẫu việc theo giai đoạn (140): route gửi đúng RPC, dữ liệu sai hình dạng → 400 trước khi tới DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhiKhoi = require('../src/routes/banGhiKhoi');
const caiDat = require('../src/routes/caiDatModule');

const MD = '30000000-0000-0000-0000-000000000003';
const ID = '40000000-0000-0000-0000-000000000004';
const NV = '50000000-0000-0000-0000-000000000005';

function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: 2 }; } }; next(); });
  app.use('/b', banGhiKhoi);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const gui = (pt, duong, body) => fetch(goc + duong, { method: pt, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('POST/PUT /viec-mau gọi luu_viec_mau; DELETE gọi xoa_viec_mau', async (t) => {
  const { goi, gui } = mo(t);
  const mau = { ma_chuan: 'b2', tieu_de: ' Gọi khách ', han_ngay: 2, nguoi_lam_id: null, checklist: ['Gọi lần 1'] };
  let r = await gui('POST', '/c/viec-mau', { module_id: MD, ...mau });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['luu_viec_mau', { p_module: MD, p_id: null, p_du_lieu: { ...mau, tieu_de: 'Gọi khách' } }]);
  r = await gui('PUT', `/c/viec-mau/${ID}`, { module_id: MD, ...mau, nguoi_lam_id: NV });
  assert.strictEqual(r.status, 200);
  assert.strictEqual(goi.at(-1)[1].p_id, ID);
  assert.strictEqual((await gui('DELETE', `/c/viec-mau/${ID}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_viec_mau', { p_id: ID }]);
});

test('/viec-mau: thiếu tên, hạn âm, checklist rỗng, khoá lạ, id sai → 400/404', async (t) => {
  const { goi, gui } = mo(t);
  const sai = [
    { module_id: MD, ma_chuan: 'b2', tieu_de: '  ' },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', han_ngay: -1 },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', checklist: [''] },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', la: 1 },
    { ma_chuan: 'b2', tieu_de: 'x' },
  ];
  for (const b of sai) assert.strictEqual((await gui('POST', '/c/viec-mau', b)).status, 400, JSON.stringify(b));
  assert.strictEqual((await gui('PUT', '/c/viec-mau/abc', { module_id: MD, ma_chuan: 'b2', tieu_de: 'x' })).status, 404);
  assert.strictEqual(goi.length, 0);
});

test('/ban-ghi/:id/viec-mau-thieu: GET đếm, POST bù', async (t) => {
  const { goi, gui } = mo(t);
  let r = await gui('GET', `/b/${ID}/viec-mau-thieu`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { thieu: 2 }]);
  assert.deepStrictEqual(goi.at(-1), ['dem_viec_mau_thieu', { p_ban_ghi: ID }]);
  r = await gui('POST', `/b/${ID}/viec-mau-thieu`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { them: 2 }]);
  assert.deepStrictEqual(goi.at(-1), ['bu_viec_mau', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui('GET', '/b/abc/viec-mau-thieu')).status, 404);
});
