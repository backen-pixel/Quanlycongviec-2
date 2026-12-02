// Theo dõi module (080–082): mỗi đường gọi đúng RPC + tham số; dữ liệu sai → 400 trước khi gọi DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const theoDoi = require('../src/routes/theoDoiModule');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';
const BG = '40000000-0000-0000-0000-000000000004';

test('theo dõi module: gọi đúng RPC, chặn dữ liệu sai', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: ten === 'danh_dau_cham_soc' ? 'id1' : ten === 'nhac_the' ? 2 : [] }; } }; next(); });
  app.use('/t', theoDoi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/t`;
  const gui = (duong, method, body) => fetch(`${url}${duong}`, { method, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

  assert.strictEqual((await fetch(`${url}/han?cong_ty_id=${CT}&module_id=${MD}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['theo_doi_han', { p_cong_ty: CT, p_module: MD, p_sap: 7 }]);
  await fetch(`${url}/han?cong_ty_id=${CT}&module_id=${MD}&sap=3`);
  assert.deepStrictEqual(goi.at(-1)[1].p_sap, 3);
  assert.strictEqual((await fetch(`${url}/han?cong_ty_id=${CT}&module_id=${MD}&sap=99`)).status, 400);

  // 248: quản lý phát sinh
  assert.strictEqual((await fetch(`${url}/phat-sinh?cong_ty_id=${CT}&module_id=${MD}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_phat_sinh', { p_cong_ty: CT, p_module: MD }]);
  // 265: bỏ module = phát sinh mọi module của công ty (trang Quản lý phát sinh của Dự án)
  assert.strictEqual((await fetch(`${url}/phat-sinh?cong_ty_id=${CT}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_phat_sinh', { p_cong_ty: CT, p_module: null }]);
  assert.strictEqual((await fetch(`${url}/phat-sinh?module_id=${MD}`)).status, 400);
  assert.strictEqual((await gui(`/phat-sinh/${BG}/nhac`, 'POST', {})).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['nhac_viec_phat_sinh', { p_viec: BG }]);
  assert.strictEqual((await gui('/phat-sinh/abc/nhac', 'POST', {})).status, 400);

  // 255–257: giao việc, lịch sự kiện, phản hồi sự kiện
  assert.strictEqual((await fetch(`${url}/viec-nhom?cong_ty_id=${CT}&module_id=${MD}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_viec_nhom', { p_cong_ty: CT, p_module: MD }]);
  assert.strictEqual((await fetch(`${url}/lich-su-kien?cong_ty_id=${CT}&tu=2026-11-01&den=2026-11-30`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['lich_su_kien', { p_cong_ty: CT, p_tu: '2026-11-01', p_den: '2026-11-30' }]);
  assert.strictEqual((await fetch(`${url}/lich-su-kien?cong_ty_id=${CT}&tu=01/11/2026&den=2026-11-30`)).status, 400);
  assert.strictEqual((await gui(`/su-kien/${BG}/phan-hoi`, 'POST', { trang_thai: 'xac_nhan' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['phan_hoi_su_kien', { p_id: BG, p_trang_thai: 'xac_nhan' }]);
  assert.strictEqual((await gui(`/su-kien/${BG}/phan-hoi`, 'POST', { trang_thai: null })).status, 200);
  assert.strictEqual((await gui(`/su-kien/${BG}/phan-hoi`, 'POST', { trang_thai: 'co' })).status, 400);
  assert.strictEqual((await gui('/su-kien/abc/phan-hoi', 'POST', { trang_thai: 'xac_nhan' })).status, 404);

  await fetch(`${url}/cham-soc?cong_ty_id=${CT}&module_id=${MD}`);
  assert.deepStrictEqual(goi.at(-1), ['ds_cham_soc', { p_cong_ty: CT, p_module: MD }]);
  assert.strictEqual((await fetch(`${url}/cham-soc?cong_ty_id=${CT}`)).status, 400);

  const r = await gui(`/cham-soc/${BG}`, 'POST', { ghi_chu: '  Gọi hỏi thăm ' });
  assert.deepStrictEqual(await r.json(), { id: 'id1' });
  assert.deepStrictEqual(goi.at(-1), ['danh_dau_cham_soc', { p_id: BG, p_ghi_chu: 'Gọi hỏi thăm' }]);
  await gui(`/cham-soc/${BG}`, 'POST', {});
  assert.strictEqual(goi.at(-1)[1].p_ghi_chu, null);
  assert.strictEqual((await gui(`/cham-soc/${BG}`, 'POST', { ghi_chu: 'x'.repeat(1001) })).status, 400);

  await gui('/cham-soc-ngay', 'PUT', { module_id: MD, ngay: 14 });
  assert.deepStrictEqual(goi.at(-1), ['dat_cham_soc_ngay', { p_module: MD, p_ngay: 14 }]);
  assert.strictEqual((await gui('/cham-soc-ngay', 'PUT', { module_id: MD, ngay: 0 })).status, 400);

  assert.strictEqual((await fetch(`${url}/nguong-nhac?module_id=x`)).status, 400);
  await gui('/nguong-nhac', 'PUT', { module_id: MD, leo_thang_ngay: 3, tiep_nhan_gio: 12 });
  assert.deepStrictEqual(goi.at(-1), ['dat_nguong_nhac', { p_module: MD, p_leo_thang_ngay: 3, p_tiep_nhan_gio: 12 }]);
  assert.strictEqual((await gui('/nguong-nhac', 'PUT', { module_id: MD, leo_thang_ngay: 61, tiep_nhan_gio: 12 })).status, 400);
  assert.strictEqual((await gui('/nguong-nhac', 'PUT', { module_id: MD, leo_thang_ngay: 2, tiep_nhan_gio: 0 })).status, 400);

  await gui(`/ghim/${BG}`, 'PUT', { ghim: true });
  assert.deepStrictEqual(goi.at(-1), ['ghim_ban_ghi', { p_id: BG, p_ghim: true }]);
  const truoc = goi.length;
  assert.strictEqual((await gui('/ghim/khong-phai-uuid', 'PUT', { ghim: true })).status, 400);
  assert.strictEqual((await gui(`/ghim/${BG}`, 'PUT', { ghim: 'co' })).status, 400);
  assert.strictEqual((await gui('/nhac', 'POST', { ids: [] })).status, 400);
  assert.strictEqual((await gui('/nhac', 'POST', { ids: ['x'] })).status, 400);
  assert.strictEqual((await gui('/nhac', 'POST', { ids: Array(101).fill(BG) })).status, 400);
  assert.strictEqual((await fetch(`${url}/viec-cua-toi`)).status, 400);
  assert.strictEqual(goi.length, truoc, 'dữ liệu sai không gọi DB');

  const n = await gui('/nhac', 'POST', { ids: [BG, BG, MD] });
  assert.deepStrictEqual(await n.json(), { so: 2 });
  assert.deepStrictEqual(goi.at(-1), ['nhac_the', { p_ids: [BG, MD] }], 'bỏ id trùng');
  await fetch(`${url}/viec-cua-toi?cong_ty_id=${CT}`);
  assert.deepStrictEqual(goi.at(-1), ['viec_cua_toi', { p_cong_ty: CT }]);

  // 420: việc tôi giao / tôi giám sát · 421: dự án của tôi lọc ở máy chủ
  await fetch(`${url}/viec-theo-vai?cong_ty_id=${CT}&vai=giam_sat`);
  assert.deepStrictEqual(goi.at(-1), ['viec_theo_vai', { p_cong_ty: CT, p_vai: 'giam_sat' }]);
  await fetch(`${url}/du-an?cong_ty_id=${CT}&cua_toi=1`);
  assert.deepStrictEqual(goi.at(-1), ['ds_du_an_cua_toi', { p_cong_ty: CT }]);
  await fetch(`${url}/du-an?cong_ty_id=${CT}`);
  assert.deepStrictEqual(goi.at(-1), ['ds_du_an', { p_cong_ty: CT }]);
  const sau = goi.length;
  assert.strictEqual((await fetch(`${url}/viec-theo-vai?cong_ty_id=${CT}&vai=khac`)).status, 400);
  assert.strictEqual((await fetch(`${url}/du-an?cong_ty_id=${CT}&cua_toi=x`)).status, 400);
  assert.strictEqual(goi.length, sau, 'vai lạ / cờ lạ không gọi DB');
});
