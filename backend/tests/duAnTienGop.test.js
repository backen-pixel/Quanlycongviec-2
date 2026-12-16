// Tổng quan dự án — vật tư (289) + tiền gộp (290): route gọi đúng hàm SQL; thiếu / sai công ty → 400 trước khi gọi DB;
// hàm trả null (không có quyền với khối) → 200 null để giao diện ẩn khối; lỗi quyền SQL → 403 không kèm số nào.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const duAnTienGop = require('../src/routes/duAnTienGop');

const CT = '10000000-0000-0000-0000-000000000001';
const DUONG = [['/vat-tu', 'tong_quan_vat_tu'], ['/tien', 'tien_cac_du_an']];

function chay(t, tra) {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), tra) }; next(); });
  app.use('/g', duAnTienGop);
  const may = app.listen(0);
  t.after(() => may.close());
  return { goi, gui: (duong) => fetch(`http://127.0.0.1:${may.address().port}${duong}`) };
}

test('vật tư + tiền gộp: gọi đúng hàm với công ty', async (t) => {
  const { goi, gui } = chay(t, { data: { so_du_an: 2 } });
  for (const [duong, ham] of DUONG) {
    const r = await gui(`/g${duong}?cong_ty_id=${CT}`);
    assert.deepStrictEqual([r.status, await r.json()], [200, { so_du_an: 2 }]);
    assert.deepStrictEqual(goi.pop(), [ham, { p_cong_ty: CT }]);
  }
});

test('vật tư + tiền gộp: thiếu hoặc sai công ty → 400, không chạm DB', async (t) => {
  const { goi, gui } = chay(t, { data: {} });
  for (const [duong] of DUONG) {
    assert.strictEqual((await gui(`/g${duong}`)).status, 400);
    assert.strictEqual((await gui(`/g${duong}?cong_ty_id=abc`)).status, 400);
  }
  assert.strictEqual((await gui(`/g/khac?cong_ty_id=${CT}`)).status, 404);
  assert.strictEqual(goi.length, 0);
});

test('vật tư + tiền gộp: hàm trả null → 200 null (giao diện ẩn khối)', async (t) => {
  const { gui } = chay(t, { data: null });
  for (const [duong] of DUONG) {
    const r = await gui(`/g${duong}?cong_ty_id=${CT}`);
    assert.deepStrictEqual([r.status, await r.json()], [200, null]);
  }
});

test('vật tư + tiền gộp: lỗi quyền của SQL → 403, thân chỉ có lời báo', async (t) => {
  const { gui } = chay(t, { error: { code: '42501', message: 'Chưa đăng nhập' } });
  for (const [duong] of DUONG) {
    const r = await gui(`/g${duong}?cong_ty_id=${CT}`);
    const than = await r.json();   // định dạng lỗi {loi, ma}: thân chỉ có loi (+ ma), không có số tiền nào
    assert.deepStrictEqual([r.status, Object.keys(than).filter((k) => k !== 'ma'), typeof than.loi], [403, ['loi'], 'string']);
  }
});
