// T-474 (T-473 6): GET /api/lich khi công ty chưa có dòng lịch trả mặc định L4 — thứ Bảy đủ công (1), không phải 0,5.
// Màn hình lấy mặc định này; bấm Lưu sẽ ghi đúng giá trị đã thấy, nên lệch DB là lỗi sai tiền BH (ngưỡng 14 ngày).
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const lich = require('../src/routes/lich');

// db giả: lich_lam_viec chưa có dòng; ngày lễ / ngày lễ mẫu trống
function dbGia() {
  const chuoi = new Proxy({}, {
    get: (_, ten) => {
      if (ten === 'then') return (xong) => xong({ data: [], error: null });
      if (ten === 'maybeSingle') return () => Promise.resolve({ data: null, error: null });
      return () => chuoi;
    },
  });
  return { from: () => chuoi };
}

test('GET /api/lich chưa có dòng lịch: mặc định T2–T7 đủ công, Chủ nhật nghỉ', async () => {
  const app = express();
  app.use((req, _res, next) => { req.db = dbGia(); next(); });
  app.use('/api/lich', lich);
  const may = app.listen(0);
  try {
    const { port } = may.address();
    const r = await fetch(`http://127.0.0.1:${port}/api/lich?cong_ty_id=10000000-0000-0000-0000-000000000001`);
    const j = await r.json();
    assert.strictEqual(r.status, 200);
    assert.strictEqual(j.lich.mac_dinh, true);
    assert.deepStrictEqual(j.lich.cong_ngay, [0, 1, 1, 1, 1, 1, 1]);
  } finally { may.close(); }
});
