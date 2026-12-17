// GET /ban-ghi?gon=1: bỏ khoá rỗng để gói Kanban nhẹ; không gon thì trả nguyên như cũ (màn Sản xuất, Kho, Kế hoạch tuần đang dùng).
process.env.SUPABASE_URL ||= 'http://127.0.0.1:9';
process.env.SUPABASE_PUBLISHABLE_KEY ||= 'khoa-gia';
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');

const CT = '11111111-1111-4111-8111-111111111111';
const MD = '22222222-2222-4222-8222-222222222222';
const THE = { id: 'a', so: 7, tieu_de: 'Thẻ', phu_trach_id: null, han_chot: null, ghim: false, xem_tien: true, gia_tri: 0, so_binh_luan: 0,
  truong: {}, nhan: [], kenh: ['zalo'], viec: [0, 0], tu_crm: false, khach_ten: '' };
const GON = { id: 'a', so: 7, tieu_de: 'Thẻ', xem_tien: true, gia_tri: 0, so_binh_luan: 0, kenh: ['zalo'], viec: [0, 0], khach_ten: '' };

async function goi(t, data, qs) {
  const nhat = {};
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async (ten, tham) => { Object.assign(nhat, { ten, tham }); return { data, error: null }; } }; next(); });
  app.use('/x', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const r = await fetch(`http://127.0.0.1:${may.address().port}/x?cong_ty_id=${CT}&module_id=${MD}${qs}`);
  return { r, than: await r.json(), nhat };
}

test('gon=1 + chi_mo=1: bỏ null / false / [] / {} — giữ số 0, chuỗi rỗng, true; so_an giữ; tham số xuống ds_ban_ghi không đổi', async (t) => {
  const { than, nhat } = await goi(t, { ds: [THE], so_an: 3 }, '&chi_mo=1&gon=1');
  assert.deepStrictEqual(than, { ds: [GON], so_an: 3 });
  assert.strictEqual(nhat.ten, 'ds_ban_ghi');
  assert.deepStrictEqual(nhat.tham, { p_cong_ty: CT, p_module: MD, p_chi_mo: true });
});

test('gon=1 dạng mảng (không chi_mo): cũng bỏ khoá rỗng', async (t) => {
  assert.deepStrictEqual((await goi(t, [THE], '&gon=1')).than, [GON]);
});

test('không gon: trả nguyên từng khoá như cũ', async (t) => {
  assert.deepStrictEqual((await goi(t, { ds: [THE], so_an: 0 }, '&chi_mo=1')).than, { ds: [THE], so_an: 0 });
  assert.deepStrictEqual((await goi(t, [THE], '')).than, [THE]);
});

test('gon khác "1" → 400', async (t) => {
  assert.strictEqual((await goi(t, [THE], '&gon=co')).r.status, 400);
});
