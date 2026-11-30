// Tổng quan dự án (287): GET /du-an/can-xu-ly gọi đúng RPC + tham số, thiếu công ty → 400 trước khi gọi DB; /du-an vẫn gọi ds_du_an.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const theoDoi = require('../src/routes/theoDoiModule');

const CT = '10000000-0000-0000-0000-000000000001';

test('dự án cần xử lý: gọi du_an_can_xu_ly theo công ty, chặn dữ liệu sai', async (t) => {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: [{ loai: 'tre' }] }; } }; next(); });
  app.use('/t', theoDoi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/t`;

  const r = await fetch(`${url}/du-an/can-xu-ly?cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), [{ loai: 'tre' }]);
  assert.deepStrictEqual(goi.at(-1), ['du_an_can_xu_ly', { p_cong_ty: CT }]);

  await fetch(`${url}/du-an?cong_ty_id=${CT}`);
  assert.deepStrictEqual(goi.at(-1), ['ds_du_an', { p_cong_ty: CT }], 'đường /du-an không bị đường mới che');

  const truoc = goi.length;
  assert.strictEqual((await fetch(`${url}/du-an/can-xu-ly`)).status, 400);
  assert.strictEqual((await fetch(`${url}/du-an/can-xu-ly?cong_ty_id=abc`)).status, 400);
  assert.strictEqual(goi.length, truoc, 'dữ liệu sai không gọi DB');
});
