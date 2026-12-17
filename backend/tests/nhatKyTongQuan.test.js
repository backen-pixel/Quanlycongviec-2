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

// 624: câu hỏi quyền không còn chặn các câu khác. Ở đây co_quyen CHỈ trả lời sau khi vai_tro đã được hỏi:
// nếu route chờ co_quyen (hoặc chờ đủ 13 câu) rồi mới hỏi vai_tro thì treo → test quá giờ.
test('tong-quan: các câu không phải nhật ký và đếm vai trò không chờ câu hỏi quyền', { timeout: 5000 }, async (t) => {
  let tha; const cho = new Promise((ok) => { tha = ok; }); const bang = [];
  const tao = (ten) => {
    bang.push(ten); if (ten === 'vai_tro') tha();
    const b = new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok({ count: 3, data: [] }) : k === 'maybeSingle' ? async () => ({ data: { he_sinh_thai_id: 'h' } }) : () => b) });
    return b;
  };
  const app = express();
  app.use((req, _r, next) => { req.db = { from: tao, rpc: () => cho.then(() => ({ data: true })) }; next(); });
  app.use('/nk', nhatKy);
  const may = app.listen(0);
  t.after(() => { may.closeAllConnections(); may.close(); });   // request treo (khi hỏng) không giữ tiến trình test
  const r = await fetch(`http://127.0.0.1:${may.address().port}/nk/tong-quan?cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 200);
  const d = await r.json();
  assert.strictEqual(d.to_chuc.vai_tro, 3);
  assert.ok(bang.indexOf('vai_tro') < bang.indexOf('nhat_ky'), 'nhật ký vẫn chờ câu hỏi quyền');
  assert.strictEqual(bang.filter((x) => x === 'nhat_ky').length, 4);
});

test('tong-quan: lỗi ở câu hỏi quyền → báo lỗi, không đọc nhat_ky', async (t) => {
  const bang = [];
  const tao = (ten) => { bang.push(ten); const b = new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok({ count: 2, data: [] }) : k === 'maybeSingle' ? async () => ({ data: null }) : () => b) }); return b; };
  const app = express();
  app.use((req, _r, next) => { req.db = { from: tao, rpc: async () => ({ data: null, error: { code: 'XX000', message: 'hỏng' } }) }; next(); });
  app.use('/nk', nhatKy);
  const may = app.listen(0);
  t.after(() => may.close());
  const r = await fetch(`http://127.0.0.1:${may.address().port}/nk/tong-quan?cong_ty_id=${CT}`);
  assert.ok(r.status >= 400, 'trạng thái ' + r.status);
  assert.ok(!bang.includes('nhat_ky'));
});

test('tong-quan: có quyền → đọc nhat_ky như cũ', async (t) => {
  const { bang, url } = chay(t, true);
  const d = await (await fetch(url)).json();
  assert.strictEqual(bang.filter((x) => x === 'nhat_ky').length, 4);
  assert.strictEqual(d.dang_nhap_hom_nay, 2);
});
