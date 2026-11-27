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
  assert.strictEqual((await fetch(`${url}/phat-sinh?cong_ty_id=${CT}`)).status, 400);
  assert.strictEqual((await gui(`/phat-sinh/${BG}/nhac`, 'POST', {})).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['nhac_viec_phat_sinh', { p_viec: BG }]);
  assert.strictEqual((await gui('/phat-sinh/abc/nhac', 'POST', {})).status, 400);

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
});
