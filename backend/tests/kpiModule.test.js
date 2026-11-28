// KPI module (100): route gửi đúng tham số RPC, tháng chuẩn hoá về ngày 1, dữ liệu sai → 400 trước khi chạm DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const kpi = require('../src/routes/kpiModule');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';
const NV = '20000000-0000-0000-0000-000000000002';

test('KPI: xếp hạng / scorecard / mục tiêu / tính lại / quy tắc', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: ten === 'tinh_lai_kpi' ? 4 : null }; } }; next(); });
  app.use('/k', kpi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/k`;
  const gui = (duong, body, method = 'PUT') => fetch(`${url}${duong}`, { method, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

  assert.strictEqual((await fetch(`${url}/xep-hang?cong_ty_id=${CT}&module_id=${MD}&thang=2026-11`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kpi_xep_hang', { p_cong_ty: CT, p_module: MD, p_thang: '2026-11-01', p_khu_vuc: null }]);
  assert.strictEqual((await fetch(`${url}/xep-hang?cong_ty_id=${CT}&module_id=${MD}&thang=11-2026`)).status, 400);

  assert.strictEqual((await fetch(`${url}/scorecard?cong_ty_id=${CT}&module_id=${MD}&thang=2026-11-15&nhan_vien_id=${NV}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kpi_scorecard', { p_cong_ty: CT, p_module: MD, p_thang: '2026-11-01', p_nhan_vien: NV }]);

  const n = goi.length;
  assert.strictEqual((await gui('/muc-tieu', { cong_ty_id: CT, module_id: MD, thang: '2026-11', diem: 10, so_chot: 1 })).status, 400, 'thiếu người / khu vực');
  assert.strictEqual((await gui('/muc-tieu', { cong_ty_id: CT, module_id: MD, thang: '2026-11', nhan_vien_id: NV, khu_vuc_id: NV, diem: 1, so_chot: null })).status, 400, 'cả hai');
  assert.strictEqual(goi.length, n, 'dữ liệu sai không chạm DB');
  assert.strictEqual((await gui('/muc-tieu', { cong_ty_id: CT, module_id: MD, thang: '2026-11', nhan_vien_id: NV, diem: 50, so_chot: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_cong_ty: CT, p_module: MD, p_thang: '2026-11-01', p_nhan_vien: NV, p_khu_vuc: null, p_diem: 50, p_so_chot: null });

  const r = await gui('/tinh-lai', { cong_ty_id: CT, module_id: MD, thang: '2026-11' }, 'POST');
  assert.deepStrictEqual(await r.json(), { so_dong: 4 });

  assert.strictEqual((await gui('/quy-tac', { module_id: MD, ds: [{ su_kien: 'vao_buoc', diem: 1 }] })).status, 400, 'vào giai đoạn thiếu giai đoạn');
  assert.strictEqual((await gui('/quy-tac', { module_id: MD, ds: [{ su_kien: 'chot', diem: 10 }, { su_kien: 'vao_buoc', buoc_id: NV, diem: 0.5 }] })).status, 200);
  assert.strictEqual(goi.at(-1)[0], 'luu_kpi_quy_tac');

  // khoá kỳ (201) + sổ điểm của thẻ (202)
  assert.strictEqual((await fetch(`${url}/khoa?cong_ty_id=${CT}&module_id=${MD}&thang=2026-11`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kpi_trang_thai_khoa', { p_cong_ty: CT, p_module: MD, p_thang: '2026-11-01' }]);
  assert.strictEqual((await gui('/khoa', { cong_ty_id: CT, module_id: MD, thang: '2026-10', khoa: true })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kpi_khoa_thang', { p_cong_ty: CT, p_module: MD, p_thang: '2026-10-01', p_khoa: true }]);
  assert.strictEqual((await fetch(`${url}/so-diem-the?ban_ghi_id=${NV}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kpi_so_diem_the', { p_ban_ghi: NV }]);
  const m = goi.length;
  assert.strictEqual((await gui('/khoa', { cong_ty_id: CT, module_id: MD, thang: '2026-10', khoa: 'co' })).status, 400, 'khoa không phải boolean');
  assert.strictEqual((await fetch(`${url}/so-diem-the?ban_ghi_id=x`)).status, 400);
  assert.strictEqual(goi.length, m, 'dữ liệu sai không chạm DB');
});
