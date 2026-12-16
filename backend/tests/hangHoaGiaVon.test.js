// 602 (T-454 PR-3): giá vốn hàng hoá chỉ trả khi cửa gia_von_hang_hoa (CSDL kiểm quyền) cho phép; route không select cột gia_von, CSV bỏ cột khi không có quyền.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hangHoa = require('../src/routes/hangHoa');

const HST = '30000000-0000-0000-0000-000000000001';
const CT = '10000000-0000-0000-0000-000000000001';
const DONG = [{ id: 'a', cong_ty_id: null, ma: 'TB-01', ten: 'Tủ', don_vi: 'm', gia_ban: 2500000, dang_dung: true, nhom: null },
  { id: 'b', cong_ty_id: CT, ma: 'TB-02', ten: 'Kệ', don_vi: 'cái', gia_ban: 900000, dang_dung: true, nhom: null }];

function chay(t, von) {
  const goi = [];
  const q = { select: (c) => (goi.push(['select', c]), q), eq: () => q, or: () => q, order: () => q, limit: async () => ({ data: DONG }) };
  const app = express();
  app.use((req, _r, next) => { req.db = { from: () => q, rpc: async (ten, p) => (goi.push([ten, p]), von) }; next(); });
  app.use('/h', hangHoa);
  const may = app.listen(0);
  t.after(() => may.close());
  return { goi, url: `http://127.0.0.1:${may.address().port}/h?he_sinh_thai_id=${HST}&cong_ty_id=${CT}` };
}

test('không bao giờ select cột gia_von bằng token người dùng', async (t) => {
  const { goi, url } = chay(t, { data: null });
  await fetch(url);
  assert.doesNotMatch(goi.find((g) => g[0] === 'select')[1], /gia_von/);
  assert.deepStrictEqual(goi.find((g) => g[0] === 'gia_von_hang_hoa'), ['gia_von_hang_hoa', { p_hst: HST, p_cong_ty: CT }]);
});

test('không có quyền (null): danh sách không có khoá gia_von, CSV không có cột Giá vốn', async (t) => {
  const { url } = chay(t, { data: null });
  const ds = await (await fetch(url)).json();
  assert.strictEqual(ds.length, 2);
  assert.ok(ds.every((h) => !('gia_von' in h)));
  const s = await (await fetch(url.replace('/h?', '/h/csv?'))).text();
  assert.doesNotMatch(s, /Giá vốn/);
});

test('lỗi cửa / sai hình dạng → đóng (không trả giá vốn), danh sách vẫn chạy', async (t) => {
  for (const von of [{ error: { code: '42883', message: 'function does not exist' } }, { data: 1 }, { data: [] }]) {
    const { url } = chay(t, von);
    const r = await fetch(url);
    assert.strictEqual(r.status, 200);
    assert.ok((await r.json()).every((h) => !('gia_von' in h)));
  }
});

test('có quyền: ghép giá vốn theo id, hàng chưa có giá vốn → null; CSV có cột', async (t) => {
  const { url } = chay(t, { data: { a: 1600000 } });
  const ds = await (await fetch(url)).json();
  assert.strictEqual(ds[0].gia_von, 1600000);
  assert.strictEqual(ds[1].gia_von, null);
  const s = await (await fetch(url.replace('/h?', '/h/csv?'))).text();
  assert.match(s, /Giá bán,Giá vốn,/);
  assert.match(s, /TB-01,Tủ,,m,2500000,1600000,/);
});
