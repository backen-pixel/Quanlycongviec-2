// Báo cáo module (053, 160): mỗi đường gọi đúng RPC + tham số; dữ liệu sai → 400 trước khi gọi DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const baoCao = require('../src/routes/baoCaoModule');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';
const NV = '20000000-0000-0000-0000-000000000002';
const KY = `cong_ty_id=${CT}&module_id=${MD}&tu=2026-11-01&den=2026-11-25`;
const P_KY = { p_cong_ty: CT, p_module: MD, p_tu: '2026-11-01', p_den: '2026-11-25' };

test('báo cáo module: gọi đúng RPC, chặn dữ liệu sai', async (t) => {
  const goi = [];
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: {} }; } }; next(); });
  app.use('/b', baoCao);
  const may = app.listen(0);
  t.after(() => may.close());
  const lay = (duong) => fetch(`http://127.0.0.1:${may.address().port}/b${duong}`);

  assert.strictEqual((await lay(`/?${KY}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_module', P_KY]);
  await lay(`/nhan-vien?${KY}`);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_nhan_vien', P_KY]);

  await lay(`/the?${KY}&chi_so=chot&nguoi=${NV}`);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_ds_the', { ...P_KY, p_chi_so: 'chot', p_nguoi: NV, p_khu_vuc: null }]);
  await lay(`/khu-vuc?${KY}`);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_khu_vuc', P_KY]);
  await lay(`/the?${KY}&chi_so=lead_nhan&khu_vuc=${NV}`);
  assert.strictEqual(goi.at(-1)[1].p_khu_vuc, NV);
  await lay(`/the?${KY}&chi_so=lead_nhan&khu_vuc=chua_co`);
  assert.strictEqual(goi.at(-1)[1].p_khu_vuc, 'chua_co');
  await lay(`/the?${KY}&chi_so=lead_nhan&nguoi=chua_giao`);
  assert.strictEqual(goi.at(-1)[1].p_nguoi, 'chua_giao');
  await lay(`/the?${KY}&chi_so=thua`);
  assert.strictEqual(goi.at(-1)[1].p_nguoi, null);

  await lay(`/to-chuc?module_id=${MD}&tu=2026-11-01&den=2026-11-25`);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_to_chuc', { p_module: MD, p_tu: '2026-11-01', p_den: '2026-11-25' }]);

  await lay(`/rui-ro?cong_ty_id=${CT}&module_id=${MD}`);
  assert.deepStrictEqual(goi.at(-1), ['bao_cao_rui_ro', { p_cong_ty: CT, p_module: MD, p_dung_ngay: 14, p_sap: 3, p_gia_tri_tu: 0 }]);
  await lay(`/rui-ro?cong_ty_id=${CT}&module_id=${MD}&dung_ngay=30&sap=7&gia_tri_tu=50000000`);
  assert.deepStrictEqual(goi.at(-1)[1], { p_cong_ty: CT, p_module: MD, p_dung_ngay: 30, p_sap: 7, p_gia_tri_tu: 50000000 });

  const truoc = goi.length;
  for (const sai of [`/the?${KY}&chi_so=xoa`, `/the?${KY}&chi_so=chot&nguoi=ai-do`, `/the?${KY}&chi_so=chot&khu_vuc=ai-do`, `/khu-vuc?cong_ty_id=${CT}&module_id=${MD}`, `/nhan-vien?cong_ty_id=${CT}&module_id=${MD}`,
    '/to-chuc?module_id=x&tu=2026-11-01&den=2026-11-25', `/rui-ro?cong_ty_id=${CT}&module_id=${MD}&dung_ngay=0`,
    `/rui-ro?cong_ty_id=${CT}&module_id=${MD}&sap=61`, `/rui-ro?cong_ty_id=${CT}&module_id=${MD}&gia_tri_tu=-1`]) {
    assert.strictEqual((await lay(sai)).status, 400, sai);
  }
  assert.strictEqual(goi.length, truoc, 'dữ liệu sai không gọi DB');
});
