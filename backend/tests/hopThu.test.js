// Hộp thư (044): lọc Trang / công ty nhận lead / lead gửi đúng tham số; thông số; sai dạng → 400.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hopThu = require('../src/routes/hopThu');

const CT = '10000000-0000-0000-0000-000000000001';
const KN = '40000000-0000-0000-0000-00000000000a';
const CN = '10000000-0000-0000-0000-000000000002';

async function moMay(t) {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: ten === 'hop_thu' ? [] : { tong: 0 } }; } }; next(); });
  app.use('/h', hopThu);
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}/h`, goi };
}

test('GET /: lọc Trang + công ty nhận lead + đã / chưa có lead', async (t) => {
  const { url, goi } = await moMay(t);
  assert.strictEqual((await fetch(`${url}?cong_ty_id=${CT}&kenh=facebook&ket_noi_id=${KN}&cong_ty_nhan_id=${CN}&lead=chua`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['hop_thu', { p_cong_ty: CT, p_tim: null, p_chua_doc: false, p_kenh: 'facebook', p_ket_noi: KN, p_cong_ty_nhan: CN, p_lead: 'chua' }]);
  await fetch(`${url}?cong_ty_id=${CT}`);
  assert.deepStrictEqual(goi.at(-1)[1], { p_cong_ty: CT, p_tim: null, p_chua_doc: false, p_kenh: null, p_ket_noi: null, p_cong_ty_nhan: null, p_lead: null });
  assert.strictEqual((await fetch(`${url}?cong_ty_id=${CT}&ket_noi_id=rac`)).status, 400);
  assert.strictEqual((await fetch(`${url}?cong_ty_id=${CT}&lead=co_khi`)).status, 400);
});

test('GET /thong-so: gửi bộ lọc; thiếu công ty → 400; không bị bắt nhầm thành /:id', async (t) => {
  const { url, goi } = await moMay(t);
  const r = await fetch(`${url}/thong-so?cong_ty_id=${CT}&kenh=zalo&cong_ty_nhan_id=${CN}`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { tong: 0 });
  assert.deepStrictEqual(goi.at(-1), ['hop_thu_thong_so', { p_cong_ty: CT, p_kenh: 'zalo', p_ket_noi: null, p_cong_ty_nhan: CN }]);
  assert.strictEqual((await fetch(`${url}/thong-so`)).status, 400);
});
