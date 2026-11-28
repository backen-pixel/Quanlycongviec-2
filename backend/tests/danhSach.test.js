// Danh sách không cắt âm thầm (T-454 K11, ADR-QLCV2-02 §5.1): helper + route tiêu biểu.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const ds = require('../src/helpers/danhSach');
const banGhi = require('../src/routes/banGhi');
const nghiPhep = require('../src/routes/nghiPhep');
const nhanVien = require('../src/routes/nhanVien');
const hopThu = require('../src/routes/hopThu');

const CT = '10000000-0000-0000-0000-000000000001';
const MD = '20000000-0000-0000-0000-000000000002';
const hang = (n) => Array.from({ length: n }, (_, i) => ({ id: i }));

test('helper: docTrang chỉ nhận so_dong 10/20/50/100, trang 1..10000', () => {
  assert.deepStrictEqual(ds.docTrang({}), { trang: 1, soDong: 20, tu: 0, den: 19 });
  assert.deepStrictEqual(ds.docTrang({ trang: '3', so_dong: '50' }), { trang: 3, soDong: 50, tu: 100, den: 149 });
  assert.ok(ds.docTrang({ so_dong: '7' }).loi);
  assert.ok(ds.docTrang({ trang: '0' }).loi);
});

test('helper: catCoTran báo da_cat đúng, không cắt khi vừa trần', () => {
  assert.deepStrictEqual(ds.catCoTran(hang(5), 5), { du_lieu: hang(5), da_cat: false });
  const r = ds.catCoTran(hang(6), 5);
  assert.strictEqual(r.du_lieu.length, 5);
  assert.strictEqual(r.da_cat, true);
});

// Giả chuỗi truy vấn Supabase: trả data/count cố định, ghi lại limit / range đã xin.
function db(data, count, nhat) {
  const q = { then: (f) => f({ data, error: null, count }) };
  for (const m of ['select', 'eq', 'neq', 'gte', 'lte', 'in', 'or', 'order', 'is']) q[m] = () => q;
  q.limit = (n) => { nhat.limit = n; return q; };
  q.range = (a, b) => { nhat.range = [a, b]; return q; };
  return { from: () => q, rpc: async (ten) => ({ data: ten === 'ds_ban_ghi' ? hang(nhat.rpcHang ?? 0) : [], error: null }) };
}
async function mo(t, router, dbGia) {
  const app = express();
  app.use((req, _r, next) => { req.db = dbGia; next(); });
  app.use('/x', router);
  const may = app.listen(0);
  t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/x`;
}

test('/ban-ghi/nguoi: vượt trần 1000 → header X-Da-Cat, thân vẫn là mảng 1000 dòng', async (t) => {
  const nhat = {};
  const url = await mo(t, banGhi, db(hang(1001), null, nhat));
  const r = await fetch(`${url}/nguoi?cong_ty_id=${CT}`);
  assert.strictEqual(nhat.limit, 1001, 'xin tran + 1 để biết có cắt');
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual((await r.json()).length, 1000);
});

test('/ban-ghi/nguoi: vừa trần → không cờ', async (t) => {
  const url = await mo(t, banGhi, db(hang(1000), null, {}));
  const r = await fetch(`${url}/nguoi?cong_ty_id=${CT}`);
  assert.strictEqual(r.headers.get('x-da-cat'), null);
  assert.strictEqual((await r.json()).length, 1000);
});

test('/nghi-phep: vượt trần 500 → X-Da-Cat', async (t) => {
  const nhat = {};
  const url = await mo(t, nghiPhep, db(hang(501), null, nhat));
  const r = await fetch(`${url}?cong_ty_id=${CT}`);
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual((await r.json()).length, 500);
});

test('/ban-ghi (ds_ban_ghi): hàm SQL trả tran + 1 dòng → cắt về trần và báo X-Da-Cat', async (t) => {
  const url = await mo(t, banGhi, db([], null, { rpcHang: 5001 }));
  const r = await fetch(`${url}?cong_ty_id=${CT}&module_id=${MD}`);
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual((await r.json()).length, 5000);
});

test('/nhan-vien/xuat: vượt trần 5000 → 503, không trả CSV thiếu', async (t) => {
  const nhat = {};
  const url = await mo(t, nhanVien, db(hang(5001), null, nhat));
  const r = await fetch(`${url}/xuat?cong_ty_id=${CT}`);
  assert.strictEqual(nhat.limit, 5001);
  assert.strictEqual(r.status, 503);
  assert.match((await r.json()).loi, /quá lớn/);
});
test('/hop-thu: hàm SQL trả 101 dòng → cắt về 100 và báo X-Da-Cat', async (t) => {
  const app = express();
  app.use((req, _r, next) => { req.db = { rpc: async () => ({ data: hang(101), error: null }) }; next(); });
  app.use('/h', hopThu);
  const may = app.listen(0);
  t.after(() => may.close());
  const r = await fetch(`http://127.0.0.1:${may.address().port}/h?cong_ty_id=${CT}`);
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual((await r.json()).length, 100);
});

test('helper: quaLon trả 503 khi mảng vượt trần, không trả khi vừa trần', () => {
  const res = { code: null, body: null, status(c) { this.code = c; return this; }, json(b) { this.body = b; return this; } };
  assert.strictEqual(ds.quaLon(res, hang(5), 5), false);
  assert.strictEqual(res.code, null);
  assert.strictEqual(ds.quaLon(res, hang(6), 5), true);
  assert.strictEqual(res.code, 503);
  assert.strictEqual(res.body.loi, ds.LOI_QUA_LON);
});

// 369: ds_ban_ghi của #22 có chi_mo=1 → trả { ds, so_an }: ds cũng bị trần 5000, so_an giữ nguyên, báo qua header.
const dbRpc = (data) => ({ from: () => ({}), rpc: async () => ({ data, error: null }) });
test('/ban-ghi chi_mo=1: { ds, so_an } có 5001 thẻ → ds cắt 5000, so_an giữ, X-Da-Cat', async (t) => {
  const url = await mo(t, banGhi, dbRpc({ ds: hang(5001), so_an: 7 }));
  const r = await fetch(`${url}?cong_ty_id=${CT}&module_id=${MD}&chi_mo=1`);
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual(r.headers.get('x-tran-dong'), '5000');
  const b = await r.json();
  assert.strictEqual(b.ds.length, 5000);
  assert.strictEqual(b.so_an, 7);
});
test('/ban-ghi chi_mo=1: { ds, so_an } vừa trần → không cờ, không cắt', async (t) => {
  const url = await mo(t, banGhi, dbRpc({ ds: hang(5000), so_an: 0 }));
  const r = await fetch(`${url}?cong_ty_id=${CT}&module_id=${MD}&chi_mo=1`);
  assert.strictEqual(r.headers.get('x-da-cat'), null);
  assert.strictEqual((await r.json()).ds.length, 5000);
});
test('/ban-ghi không chi_mo: mảng 5001 → cắt 5000 và X-Da-Cat (dạng mảng)', async (t) => {
  const url = await mo(t, banGhi, dbRpc(hang(5001)));
  const r = await fetch(`${url}?cong_ty_id=${CT}&module_id=${MD}`);
  assert.strictEqual(r.headers.get('x-da-cat'), '1');
  assert.strictEqual((await r.json()).length, 5000);
});

test('/ban-ghi/tong-quan: số liệu tổng hợp trả nguyên, KHÔNG bị cắt trần danh sách / không cờ X-Da-Cat (S-1)', async (t) => {
  const url = await mo(t, banGhi, dbRpc(hang(5001)));
  const r = await fetch(`${url}/tong-quan?cong_ty_id=${CT}&module_id=${MD}`);
  assert.strictEqual(r.headers.get('x-da-cat'), null);
  assert.strictEqual((await r.json()).length, 5001);
});
