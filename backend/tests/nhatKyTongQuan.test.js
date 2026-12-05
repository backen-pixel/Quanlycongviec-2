// Vòng 6 G1: GET /tong-quan không đọc bảng nhat_ky khi người dùng không có nhat_ky.xem ở công ty (RLS quét cả bảng → quá 8 giây → 500).
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const nhatKy = require('../src/routes/nhatKy');

const CT = '10000000-0000-0000-0000-000000000001';

function chay(t, coQuyen) {
  const bang = [];
  // builder giả: mọi hàm lọc trả chính nó, await ra { count: 2, data: [] }
  const tao = (ten) => {
    bang.push(ten);
    const b = new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok({ count: 2, data: [] }) : k === 'maybeSingle' ? async () => ({ data: null }) : () => b) });
    return b;
  };
  const app = express();
  app.use((req, _r, next) => { req.db = { from: tao, rpc: async () => ({ data: coQuyen }) }; next(); });
  app.use('/nk', nhatKy);
  const may = app.listen(0);
  t.after(() => may.close());
  return { bang, url: `http://127.0.0.1:${may.address().port}/nk/tong-quan?cong_ty_id=${CT}` };
}

test('tong-quan: không quyền nhật ký → không đọc nhat_ky, ô nhật ký = 0', async (t) => {
  const { bang, url } = chay(t, false);
  const r = await fetch(url);
  assert.strictEqual(r.status, 200);
  const d = await r.json();
  assert.ok(!bang.includes('nhat_ky'), 'không đọc nhat_ky');
  assert.strictEqual(d.dang_nhap_hom_nay, 0);
  assert.deepStrictEqual(d.hoat_dong, []);
  assert.strictEqual(d.nhan_su.dang_lam, 2);
});

test('tong-quan: có quyền → đọc nhat_ky như cũ', async (t) => {
  const { bang, url } = chay(t, true);
  const d = await (await fetch(url)).json();
  assert.strictEqual(bang.filter((x) => x === 'nhat_ky').length, 4);
  assert.strictEqual(d.dang_nhap_hom_nay, 2);
});
