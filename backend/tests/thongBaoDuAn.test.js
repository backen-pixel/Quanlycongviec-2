// Thông báo theo dự án (440): route gọi đúng hàm SQL; deal sai → 400 trước khi gọi DB; không deal = mọi dự án / nhóm "Khác".
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const luong = require('../src/routes/luong');

const ID = '10000000-0000-0000-0000-000000000001';

function chay(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'thong_bao_du_an' ? [] : 2 }) }; next(); });
  app.use('/l', luong);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}/l/thong-bao/du-an`;
  const doc = (body) => fetch(`${goc}/da-doc`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  return { goi, goc, doc };
}

test('thông báo dự án: đọc mọi dự án / một dự án; deal sai không chạm DB', async (t) => {
  const { goi, goc } = chay(t);
  assert.deepStrictEqual([(await fetch(goc)).status, (await fetch(`${goc}?deal=${ID}`)).status], [200, 200]);
  assert.strictEqual((await fetch(`${goc}?deal=abc`)).status, 400);
  assert.deepStrictEqual(goi, [['thong_bao_du_an', { p_deal: null }], ['thong_bao_du_an', { p_deal: ID }]]);
});

test('thông báo dự án: đã đọc theo nhóm (deal null = Khác); deal sai không chạm DB', async (t) => {
  const { goi, doc } = chay(t);
  const r = await doc({ deal: ID });
  assert.deepStrictEqual([r.status, await r.json()], [200, { so: 2 }]);
  assert.strictEqual((await doc({})).status, 200);
  assert.strictEqual((await doc({ deal: 'abc' })).status, 400);
  assert.deepStrictEqual(goi, [['danh_dau_thong_bao_du_an', { p_deal: ID }], ['danh_dau_thong_bao_du_an', { p_deal: null }]]);
});

test('thông báo dự án (629): /dem gọi hàm đếm, không gọi hàm danh sách; deal sai không chạm DB', async (t) => {
  const { goi, goc } = chay(t);
  const r = await fetch(`${goc}/dem`);
  assert.deepStrictEqual([r.status, await r.json()], [200, 2]);
  assert.strictEqual((await fetch(`${goc}/dem?deal=${ID}`)).status, 200);
  assert.strictEqual((await fetch(`${goc}/dem?deal=abc`)).status, 400);
  assert.deepStrictEqual(goi, [['thong_bao_du_an_dem', { p_deal: null }], ['thong_bao_du_an_dem', { p_deal: ID }]]);
});
