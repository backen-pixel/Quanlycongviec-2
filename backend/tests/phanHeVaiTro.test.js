// Phân hệ của vai trò (276): route gọi đúng hàm SQL; phân hệ lạ / hệ sinh thái sai → 400 trước khi gọi DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const phanQuyen = require('../src/routes/phanQuyen');

const HST = '30000000-0000-0000-0000-000000000001';

test('276 đổi phân hệ vai trò', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: null }) }; next(); });
  app.use('/p', phanQuyen);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (duong, body) => fetch(`http://127.0.0.1:${may.address().port}${duong}`, { method: 'PUT', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

  assert.strictEqual((await gui(`/p/${HST}/quan_doc_xuong/phan-he`, { phan_he: 'san_xuat' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_phan_he_vai_tro', { p_hst: HST, p_ma: 'quan_doc_xuong', p_phan_he: 'san_xuat' }]);
  assert.strictEqual((await gui(`/p/${HST}/quan_doc_xuong/phan-he`, { phan_he: 'abc' })).status, 400);
  assert.strictEqual((await gui('/p/x/quan_doc_xuong/phan-he', { phan_he: 'crm' })).status, 400);
  assert.strictEqual(goi.length, 1);
});
