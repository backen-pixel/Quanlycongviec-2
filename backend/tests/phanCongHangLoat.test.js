// Phân công hàng loạt + người mặc định theo giai đoạn (120): route gửi đúng RPC, dữ liệu sai hình dạng → 400 trước khi tới DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');
const caiDat = require('../src/routes/caiDatModule');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '30000000-0000-0000-0000-000000000003';
const ID = '40000000-0000-0000-0000-000000000004';
const NV = '50000000-0000-0000-0000-000000000005';

function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: { thanh_cong: 1, tu_choi: 0, loi: [] } }; } }; next(); });
  app.use('/b', banGhi);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const gui = (pt, duong, body) => fetch(goc + duong, { method: pt, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  return { goi, gui };
}

test('POST /hang-loat gửi đúng RPC cho từng loại việc', async (t) => {
  const { goi, gui } = mo(t);
  const r = await gui('POST', '/b/hang-loat', { ids: [ID], viec: 'phu_trach', du_lieu: { phu_trach_id: NV } });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { thanh_cong: 1, tu_choi: 0, loi: [] });
  assert.deepStrictEqual(goi.at(-1), ['thao_tac_hang_loat', { p_ids: [ID], p_viec: 'phu_trach', p_du_lieu: { phu_trach_id: NV } }]);
  assert.strictEqual((await gui('POST', '/b/hang-loat', { ids: [ID], viec: 'han', du_lieu: { han_chot: null } })).status, 200);
  assert.strictEqual((await gui('POST', '/b/hang-loat', { ids: [ID], viec: 'buoc', du_lieu: { buoc_id: MD, ly_do: 'Khách huỷ' } })).status, 200);
  assert.strictEqual((await gui('POST', '/b/hang-loat', { ids: [ID], viec: 'tham_gia', du_lieu: { nguoi: [NV] } })).status, 200);
});

test('POST /hang-loat: việc lạ, chưa chọn thẻ, quá 200 thẻ, dữ liệu sai → 400', async (t) => {
  const { goi, gui } = mo(t);
  const sai = [
    { ids: [ID], viec: 'xoa', du_lieu: {} },
    { ids: [], viec: 'han', du_lieu: { han_chot: '2027-01-01' } },
    { ids: Array(201).fill(ID), viec: 'han', du_lieu: { han_chot: '2027-01-01' } },
    { ids: [ID], viec: 'han', du_lieu: { han_chot: '01/01/2027' } },
    { ids: [ID], viec: 'tham_gia', du_lieu: { nguoi: [] } },
    { ids: [ID], viec: 'phu_trach', du_lieu: { phu_trach_id: NV, han_chot: null } },
  ];
  for (const b of sai) assert.strictEqual((await gui('POST', '/b/hang-loat', b)).status, 400, JSON.stringify(b).slice(0, 80));
  assert.strictEqual(goi.length, 0);
});

test('PUT /nguoi-mac-dinh gọi luu_nguoi_mac_dinh; quá 10 người → 400', async (t) => {
  const { goi, gui } = mo(t);
  const ds = [{ buoc_id: MD, nguoi: [NV] }];
  assert.strictEqual((await gui('PUT', '/c/nguoi-mac-dinh', { module_id: MD, cong_ty_id: CT, ds })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_nguoi_mac_dinh', { p_module: MD, p_cong_ty: CT, p_ds: ds }]);
  assert.strictEqual((await gui('PUT', '/c/nguoi-mac-dinh', { module_id: MD, cong_ty_id: CT, ds: [{ buoc_id: MD, nguoi: Array(11).fill(NV) }] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/nguoi-mac-dinh', { module_id: MD, ds })).status, 400);
});

test('GET /khong-nguoi-giu (487): gửi đúng RPC; thiếu / sai công ty → 400', async (t) => {
  const { goi, gui } = mo(t);
  const g = (q) => gui('GET', `/b/khong-nguoi-giu${q}`);
  assert.strictEqual((await g(`?cong_ty_id=${CT}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['deal_khong_nguoi_giu', { p_cong_ty: CT }]);
  assert.strictEqual((await g('')).status, 400);
  assert.strictEqual((await g('?cong_ty_id=x')).status, 400);
});
