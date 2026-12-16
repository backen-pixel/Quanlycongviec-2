// Tổng quan dự án — phần ERP (288): route gọi đúng tong_quan_erp; thiếu / sai công ty → 400 trước khi gọi DB; lỗi quyền SQL → 403.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const duAnErp = require('../src/routes/duAnErp');

const ID = '10000000-0000-0000-0000-000000000001';
const KQ = { san_xuat: { cho_nhan: 1 }, giao_lap: null, phat_sinh: null, lich: [], can_xu_ly: [] };

function chay(t, loi) {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), loi ? { error: loi } : { data: KQ }) }; next(); });
  app.use('/e', duAnErp);
  const may = app.listen(0);
  t.after(() => may.close());
  return { goi, gui: (duong) => fetch(`http://127.0.0.1:${may.address().port}${duong}`) };
}

test('tổng quan ERP: gọi tong_quan_erp, phần thiếu quyền (null) trả nguyên', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/e?cong_ty_id=${ID}`);
  assert.deepStrictEqual([r.status, await r.json()], [200, KQ]);
  assert.deepStrictEqual(goi, [['tong_quan_erp', { p_cong_ty: ID }]]);
});

test('tổng quan ERP: thiếu / sai công ty → 400, không chạm DB', async (t) => {
  const { goi, gui } = chay(t);
  for (const d of ['/e', '/e?cong_ty_id=abc', `/e?cong_ty_id=${ID}&cong_ty_id=${ID}`]) assert.strictEqual((await gui(d)).status, 400, d);
  assert.strictEqual(goi.length, 0);
});

test('tổng quan ERP: lỗi quyền của SQL → 403', async (t) => {
  const { gui } = chay(t, { code: '42501', message: 'Chưa đăng nhập' });
  const r = await gui(`/e?cong_ty_id=${ID}`);
  const than = await r.json();   // định dạng lỗi {loi, ma}: chỉ so loi và mã HTTP
  assert.deepStrictEqual([r.status, than.loi], [403, 'Chưa đăng nhập']);
});
