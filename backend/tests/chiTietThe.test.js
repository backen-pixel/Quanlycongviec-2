// Chi tiết thẻ gói A (210): PATCH thẻ nhận khu_vuc_id; PATCH khách của thẻ nhận tên công ty / MST / nguồn; dữ liệu sai → 400.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');

const CT = '10000000-0000-0000-0000-000000000001';
const BG = '50000000-0000-0000-0000-000000000006';
const KH = '40000000-0000-0000-0000-000000000004';
const KV = '60000000-0000-0000-0000-000000000007';

function chay(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    const q = { select: () => q, eq: () => q, maybeSingle: async () => ({ data: { cong_ty_id: CT, doi_tac_id: KH } }) };
    req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: null }; }, from: () => q };
    next();
  });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (duong, than) => fetch(`http://127.0.0.1:${may.address().port}/b${duong}`,
    { method: 'PATCH', headers: { 'content-type': 'application/json' }, body: JSON.stringify(than) });
  return { goi, gui };
}

test('PATCH /:id: đổi / bỏ khu vực gửi sua_ban_ghi; khu vực rác, trường lạ → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/${BG}`, { khu_vuc_id: KV })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['sua_ban_ghi', { p_id: BG, p_du_lieu: { khu_vuc_id: KV } }]);
  assert.strictEqual((await gui(`/${BG}`, { khu_vuc_id: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { khu_vuc_id: null });
  assert.strictEqual((await gui(`/${BG}`, { khu_vuc_id: 'mien-nam' })).status, 400);
  assert.strictEqual((await gui(`/${BG}`, { phong_ban_id: KV })).status, 400);
  assert.strictEqual(goi.length, 2);
});

test('PATCH /:id/khach: tên công ty, MST, nguồn gửi luu_doi_tac theo công ty của thẻ; MST / nguồn sai dạng → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/${BG}/khach`, { ten_cong_ty: 'Công ty D', ma_so_thue: '0312345678', nguon: 'zalo' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_doi_tac', { p_cong_ty: CT, p_id: KH, p_du_lieu: { ten_cong_ty: 'Công ty D', ma_so_thue: '0312345678', nguon: 'zalo' } }]);
  assert.strictEqual((await gui(`/${BG}/khach`, { nguon: null, ma_so_thue: '' })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { nguon: null, ma_so_thue: null });
  for (const sai of [{ nguon: 'Tik-Tok' }, { nguon: '' }, { ma_so_thue: '12AB' }, { loai: 'ncc' }, {}]) {
    assert.strictEqual((await gui(`/${BG}/khach`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 2);
});
