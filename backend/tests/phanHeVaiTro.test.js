// Phân hệ của vai trò (276): route gọi đúng hàm SQL; phân hệ lạ / hệ sinh thái sai → 400 trước khi gọi DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const phanQuyen = require('../src/routes/phanQuyen');

const HST = '30000000-0000-0000-0000-000000000001';

test('276 đổi phân hệ vai trò', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: null }) }; next(); });
  app.use('/p', phanQuyen);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (duong, body) => fetch(`http://127.0.0.1:${may.address().port}${duong}`, { method: 'PUT', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

  assert.strictEqual((await gui(`/p/${HST}/quan_doc_xuong/phan-he`, { phan_he: 'san_xuat' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_phan_he_vai_tro', { p_hst: HST, p_ma: 'quan_doc_xuong', p_phan_he: 'san_xuat' }]);
  assert.strictEqual((await gui(`/p/${HST}/quan_doc_xuong/phan-he`, { phan_he: 'abc' })).status, 400);
  assert.strictEqual((await gui('/p/x/quan_doc_xuong/phan-he', { phan_he: 'crm' })).status, 400);
  assert.strictEqual(goi.length, 1);
});

// T-454 597 v2 — POST /:hst (tạo vai trò): cửa ghi chuẩn (K4/K7b: bắt buộc ly_do + request_id + version) rồi gán phân hệ (276, lần gọi riêng).
test('POST tạo vai trò: cửa ghi luu_vai_tro rồi dat_phan_he_vai_tro', async (t) => {
  const R = '67b00000-0000-4000-8000-000000000001';
  const KQ = { version: 4, ma: 'tu_cua_ghi' }; // cố ý có `ma` lạ để thử: lỗi gán phân hệ không bị kết quả cửa ghi đè mã lỗi
  let loiPhanHe = null;
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return ten === 'dat_phan_he_vai_tro' && loiPhanHe ? { data: null, error: loiPhanHe } : { data: KQ }; } };
    next();
  });
  app.use('/p', phanQuyen);
  const may = app.listen(0);
  t.after(() => may.close());
  const tao = (body) => fetch(`http://127.0.0.1:${may.address().port}/p/${HST}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const goc = { ma: 'quan_doc_xuong', ten: 'Quản đốc xưởng', ly_do: 'Thêm vai trò mới', request_id: R, version: 1 };

  // (a) có phan_he hợp lệ: cửa ghi trước, phân hệ sau, đúng tham số
  let r = await tao({ ...goc, phan_he: 'san_xuat' });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(await r.json(), { ok: true, ...KQ });
  assert.deepStrictEqual(goi.map((g) => g[0]), ['luu_vai_tro', 'dat_phan_he_vai_tro']);
  assert.strictEqual(goi[0][1].p_ly_do, 'Thêm vai trò mới');
  assert.strictEqual(goi[0][1].p_request_id, R);
  assert.strictEqual(goi[0][1].p_tao_moi, true);
  assert.deepStrictEqual(goi[1][1], { p_hst: HST, p_ma: 'quan_doc_xuong', p_phan_he: 'san_xuat' });

  // (b) không có phan_he: không gọi dat_phan_he_vai_tro
  goi.length = 0;
  r = await tao(goc);
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.map((g) => g[0]), ['luu_vai_tro']);

  // (c) phan_he sai → 400, không gọi RPC nào
  goi.length = 0;
  r = await tao({ ...goc, phan_he: 'abc' });
  assert.strictEqual(r.status, 400);
  assert.strictEqual(goi.length, 0);

  // (d) thiếu ly_do → 400 KHONG_HOP_LE, không gọi RPC nào
  const { ly_do: _bo, ...khongLyDo } = goc;
  r = await tao({ ...khongLyDo, phan_he: 'crm' });
  assert.strictEqual(r.status, 400);
  assert.strictEqual((await r.json()).ma, 'KHONG_HOP_LE');
  assert.strictEqual(goi.length, 0);

  // (e)(f) dat_phan_he_vai_tro lỗi 42501 → 403; vai trò đã tạo (có kết quả cửa ghi); mã lỗi không bị kết quả cửa ghi đè
  loiPhanHe = { code: '42501', message: 'Chỉ quản trị mới đổi được phân hệ' };
  r = await tao({ ...goc, phan_he: 'crm' });
  assert.strictEqual(r.status, 403);
  const b = await r.json();
  assert.strictEqual(b.da_tao_vai_tro, true);
  assert.match(b.loi, /Đã tạo vai trò nhưng chưa gán được phân hệ/);
  assert.strictEqual(b.version, 4);
  assert.notStrictEqual(b.ma, 'tu_cua_ghi');
  assert.ok(b.ma);
});
