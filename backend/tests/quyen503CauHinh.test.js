// T-454 K3 — Bước 1 Móng — ADR-QLCV2-02 §5.1: lỗi đọc quyền → 503 (fail closed), /cau-hinh kiểm quyền.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const { doiLoi, traLoiQuyen } = require('../src/helpers/loiSupabase');
const { taoRouter } = require('../src/routes/ketNoi');

const CT = '10000000-0000-0000-0000-000000000001';

test('doiLoi: lỗi kết nối / CSDL không sẵn sàng → 503, không phải 500', () => {
  for (const code of ['08006', '08001', '53300', '57P01', 'PGRST000', 'PGRST002']) {
    assert.strictEqual(doiLoi({ code, message: 'x' }).status, 503, code);
  }
  assert.strictEqual(doiLoi({ message: 'fetch failed' }).status, 503);
  assert.strictEqual(doiLoi({ code: 'XX000' }).status, 500, 'lỗi lạ khác vẫn 500');
});

test('traLoiQuyen: 42501 → 403; mọi lỗi khác khi đọc quyền → 503 (không cho qua)', () => {
  const ra = (e) => { let s, b; traLoiQuyen({ status: (x) => { s = x; return { json: (j) => { b = j; } }; } }, e); return [s, b.loi]; };
  assert.strictEqual(ra({ code: '42501', message: 'permission denied for function x' })[0], 403);
  assert.deepStrictEqual(ra({ code: 'XX000', message: 'boom' }), [503, 'Không kiểm được quyền, thử lại sau']);
  assert.strictEqual(ra({ message: 'fetch failed' })[0], 503);
});

function dbGia(rpcs, tu = {}) {
  const chuoi = () => ({ select: () => chuoi(), eq: () => chuoi(), maybeSingle: async () => ({ data: tu.congTy ?? null }) });
  return { from: () => chuoi(), rpc: async (ten) => rpcs[ten] ?? { data: null } };
}
async function moMay(t, db) {
  const app = express();
  app.use(express.json());
  app.use((req, _res, next) => { req.user = { id: 'u1' }; req.db = db; next(); });
  app.use('/api/ket-noi', taoRouter({ env: { KHOA_TOKEN_KENH: 'k', FB_APP_ID: '1', FB_APP_SECRET: 'bi-mat', APP_URL: 'https://qlcv.test' }, goiMang: async () => ({}), quanTri: () => db }));
  const may = app.listen(0);
  t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/api/ket-noi`;
}

test('GET /ket-noi/cau-hinh: không có quyền quản lý kết nối → 403, không lộ gì', async (t) => {
  const url = await moMay(t, dbGia({ quan_ly_ket_noi: { data: false } }));
  const r = await fetch(`${url}/cau-hinh?cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 403);
  assert.ok(!JSON.stringify(await r.json()).includes('webhook'));
});

test('GET /ket-noi/cau-hinh: thiếu công ty → 400; lỗi đọc quyền → 503; có quyền → 200', async (t) => {
  const url = await moMay(t, dbGia({ quan_ly_ket_noi: { data: true } }));
  assert.strictEqual((await fetch(`${url}/cau-hinh`)).status, 400);
  assert.strictEqual((await fetch(`${url}/cau-hinh?cong_ty_id=${CT}`)).status, 200);
  const url2 = await moMay(t, dbGia({ quan_ly_ket_noi: { error: { message: 'fetch failed' } } }));
  const r = await fetch(`${url2}/cau-hinh?cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 503);
  assert.strictEqual((await r.json()).loi, 'Không kiểm được quyền, thử lại sau');
  const url3 = await moMay(t, dbGia({ quan_ly_ket_noi: { error: { code: '42501', message: 'permission denied for function' } } }));
  assert.strictEqual((await fetch(`${url3}/cau-hinh?cong_ty_id=${CT}`)).status, 403);
});

test('bat-dau: lỗi đọc quyền (lỗi lạ) → 503, không 500', async (t) => {
  const url = await moMay(t, dbGia({ quan_ly_ket_noi: { error: { code: 'XX000', message: 'boom' } } }));
  const r = await fetch(`${url}/facebook/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) });
  assert.strictEqual(r.status, 503);
});
