// Trường tự thêm (075) + nhãn (076): route gửi đúng RPC, dữ liệu sai hình dạng → 400 trước khi tới DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');
const caiDat = require('../src/routes/caiDatModule');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';
const ID = '40000000-0000-0000-0000-000000000004';
const TR = '50000000-0000-0000-0000-000000000005';

function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: ID }; } }; next(); });
  app.use('/b', banGhi);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const gui = (pt, duong, body) => fetch(goc + duong, { method: pt, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  return { goi, gui };
}

test('tạo thẻ kèm trường; khoá không phải uuid → 400', async (t) => {
  const { goi, gui } = mo(t);
  const r = await gui('POST', '/b', { cong_ty_id: CT, module_id: MD, tieu_de: 'A', truong: { [TR]: 'Đại lý' } });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_ban_ghi', { p_cong_ty: CT, p_module: MD, p_du_lieu: { tieu_de: 'A', truong: { [TR]: 'Đại lý' } } }]);
  assert.strictEqual((await gui('POST', '/b', { cong_ty_id: CT, module_id: MD, tieu_de: 'A', truong: { loai: 'x' } })).status, 400);
  assert.strictEqual((await gui('POST', '/b', { cong_ty_id: CT, module_id: MD, tieu_de: 'A', truong: { [TR]: { a: 1 } } })).status, 400);
});

test('PUT /:id/truong và /:id/nhan gọi RPC; dữ liệu sai → 400', async (t) => {
  const { goi, gui } = mo(t);
  assert.strictEqual((await gui('PUT', `/b/${ID}/truong`, { truong: { [TR]: null } })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_truong_ban_ghi', { p_id: ID, p_truong: { [TR]: null } }]);
  assert.strictEqual((await gui('PUT', `/b/${ID}/nhan`, { nhan: [TR] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_nhan_ban_ghi', { p_id: ID, p_nhan: [TR] }]);
  assert.strictEqual((await gui('PUT', `/b/${ID}/nhan`, { nhan: ['x'] })).status, 400);
  assert.strictEqual((await gui('PUT', `/b/${ID}/nhan`, { nhan: Array(21).fill(TR) })).status, 400);
});

test('cài đặt trường / nhãn: trường mới thiếu kiểu, màu lạ → 400', async (t) => {
  const { goi, gui } = mo(t);
  const ds = [{ id: TR, ten: 'Loại lead', lua_chon: ['Đại lý'] }, { ten: 'Người giới thiệu', kieu: 'chu' }];
  assert.strictEqual((await gui('PUT', '/c/truong', { module_id: MD, ds })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_module_truong', { p_module: MD, p_ds: ds }]);
  assert.strictEqual((await gui('PUT', '/c/truong', { module_id: MD, ds: [{ ten: 'X' }] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/nhan', { module_id: MD, ds: [{ ten: 'VIP', mau: 'do' }] })).status, 200);
  assert.strictEqual((await gui('PUT', '/c/nhan', { module_id: MD, ds: [{ ten: 'VIP', mau: 'hong' }] })).status, 400);
});
