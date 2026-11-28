// Tổng quan module (047): GET /ban-ghi/tong-quan gửi đúng tham số; thiếu → 400; không bị bắt nhầm thành /:id.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';

test('GET /tong-quan: gọi tong_quan_module; thiếu module → 400', async (t) => {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: { mo: 3 } }; } }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/b`;
  const r = await fetch(`${url}/tong-quan?cong_ty_id=${CT}&module_id=${MD}`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { mo: 3 });
  assert.deepStrictEqual(goi.at(-1), ['tong_quan_module', { p_cong_ty: CT, p_module: MD }]);
  assert.strictEqual((await fetch(`${url}/tong-quan?cong_ty_id=${CT}`)).status, 400);
});
