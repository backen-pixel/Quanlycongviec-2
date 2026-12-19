// 602: mock cửa gia_von_hang_hoa trả {} (có quyền, chưa hàng nào có giá vốn) → CSV vẫn có cột Giá vốn, ô trống.
// Hàng hoá (065): GET lọc đúng HST + (chung | công ty); CSV có tiêu đề tiếng Việt, chặn công thức; PUT gọi luu_hang_hoa, dữ liệu sai → 400.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hangHoa = require('../src/routes/hangHoa');

const HST = '30000000-0000-0000-0000-000000000001';
const CT = '10000000-0000-0000-0000-000000000001';
const DONG = [{ id: 'a', cong_ty_id: null, ma: 'TB-01', ten: '=SUM(A1)', don_vi: 'm', gia_ban: 2500000, mo_ta: null, dang_dung: true, nhom: { id: 'n', ten: 'Tủ bếp' } }];

function chay(t) {
  const goi = [];
  const q = { select: () => q, eq: (...a) => (goi.push(['eq', ...a]), q), or: (s) => (goi.push(['or', s]), q), order: () => q,
    limit: async () => ({ data: DONG }) };
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { from: (b) => (goi.push(['from', b]), q), rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'gia_von_hang_hoa' ? {} : 1 }) }; next(); });
  app.use('/h', hangHoa);
  const may = app.listen(0);
  t.after(() => may.close());
  return { goi, url: `http://127.0.0.1:${may.address().port}/h` };
}

test('GET: lọc HST + hàng chung hoặc của công ty; thiếu → 400', async (t) => {
  const { goi, url } = chay(t);
  const r = await fetch(`${url}?he_sinh_thai_id=${HST}&cong_ty_id=${CT}`);
  assert.strictEqual(r.status, 200);
  assert.strictEqual((await r.json())[0].ma, 'TB-01');
  assert.deepStrictEqual(goi.slice(0, 3), [['from', 'hang_hoa'], ['eq', 'he_sinh_thai_id', HST], ['or', `cong_ty_id.is.null,cong_ty_id.eq.${CT}`]]);
  assert.strictEqual((await fetch(`${url}?he_sinh_thai_id=${HST}`)).status, 400);
  assert.strictEqual((await fetch(`${url}?he_sinh_thai_id=${HST}&cong_ty_id=x),cong_ty_id.not.is.null`)).status, 400);
});

test('GET /csv: tiêu đề tiếng Việt, nhóm theo tên, chặn công thức', async (t) => {
  const { url } = chay(t);
  const r = await fetch(`${url}/csv?he_sinh_thai_id=${HST}&cong_ty_id=${CT}`);
  const s = await r.text();
  assert.match(r.headers.get('content-type'), /text\/csv/);
  assert.match(s, /^\uFEFF?Mã,Tên hàng,Nhóm,Đơn vị,Giá bán,Giá vốn,VAT %,Quy cách,Mô tả,Đang dùng,Phạm vi\r\n/);
  assert.match(s, /TB-01,'=SUM\(A1\),Tủ bếp,m,2500000,,,,,Có,Dùng chung/);
});

test('PUT: gọi luu_hang_hoa; mã sai / giá âm / rỗng → 400', async (t) => {
  const { goi, url } = chay(t);
  const gui = (b) => fetch(url, { method: 'PUT', headers: { 'content-type': 'application/json' }, body: JSON.stringify(b) });
  const ds = [{ ma: 'TB-01', ten: 'Tủ bếp', gia_ban: 100, nhom: 'Tủ bếp' }];
  const r = await gui({ he_sinh_thai_id: HST, cong_ty_id: null, ds });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { so_dong: 1 });
  assert.deepStrictEqual(goi.at(-1), ['luu_hang_hoa', { p_hst: HST, p_cong_ty: null, p_ds: ds }]);
  assert.strictEqual((await gui({ he_sinh_thai_id: HST, cong_ty_id: CT, ds: [{ ma: 'có dấu', ten: 'x' }] })).status, 400);
  assert.strictEqual((await gui({ he_sinh_thai_id: HST, cong_ty_id: CT, ds: [{ ma: 'A', ten: 'x', gia_ban: -1 }] })).status, 400);
  assert.strictEqual((await gui({ he_sinh_thai_id: HST, cong_ty_id: CT, ds: [] })).status, 400);
});

// 563: mẫu quy cách theo nhóm hàng
test('[QC-X7] GET /nhom: lọc HST + nhóm chung hoặc của công ty; thiếu → 400', async (t) => {
  const { goi, url } = chay(t);
  assert.strictEqual((await fetch(`${url}/nhom?he_sinh_thai_id=${HST}&cong_ty_id=${CT}`)).status, 200);
  assert.deepStrictEqual(goi.slice(0, 3), [['from', 'hang_hoa_nhom'], ['eq', 'he_sinh_thai_id', HST], ['or', `cong_ty_id.is.null,cong_ty_id.eq.${CT}`]]);
  assert.strictEqual((await fetch(`${url}/nhom?he_sinh_thai_id=${HST}`)).status, 400);
});

test('[QC-X7] PUT /nhom/:id/mau: gọi luu_mau_quy_cach; null = bỏ mẫu; khuôn sai → 400', async (t) => {
  const { goi, url } = chay(t);
  const N = '40000000-0000-0000-0000-000000000001';
  const gui = (b, id = N) => fetch(`${url}/nhom/${id}/mau`, { method: 'PUT', headers: { 'content-type': 'application/json' }, body: JSON.stringify(b) });
  const mau = { truong: [{ ma: 'ngang', nhan: 'Ngang', kieu: 'so', don_vi: 'mm' }, { ma: 'cao', nhan: 'Cao', kieu: 'so' }], he_so: { kieu: 'm2', a: 'ngang', b: 'cao' } };
  assert.strictEqual((await gui({ mau })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_mau_quy_cach', { p_nhom: N, p_mau: mau }]);
  assert.strictEqual((await gui({ mau: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_mau_quy_cach', { p_nhom: N, p_mau: null }]);
  assert.strictEqual((await gui({ mau: { truong: [] } })).status, 400);
  assert.strictEqual((await gui({ mau: { truong: [{ ma: 'Có Dấu', nhan: 'X', kieu: 'so' }] } })).status, 400);
  assert.strictEqual((await gui({ mau: { truong: [{ ma: 'a', nhan: 'X', kieu: 'ngay' }] } })).status, 400);
  // [QC-X2] hệ số m dài / m² thiếu trường A, B (642)
  const t1 = [{ ma: 'ngang', nhan: 'Ngang', kieu: 'so' }, { ma: 'cao', nhan: 'Cao', kieu: 'so' }];
  assert.strictEqual((await gui({ mau: { truong: t1, he_so: { kieu: 'm_dai' } } })).status, 400);
  assert.strictEqual((await gui({ mau: { truong: t1, he_so: { kieu: 'm_dai', a: null } } })).status, 400);
  assert.strictEqual((await gui({ mau: { truong: t1, he_so: { kieu: 'm2', a: 'ngang' } } })).status, 400);
  assert.strictEqual((await gui({ mau: { truong: t1, he_so: { kieu: 'm_dai', a: 'ngang' } } })).status, 200);
  assert.strictEqual((await gui({ mau: { truong: t1, he_so: { kieu: 'cai' } } })).status, 200);
  assert.strictEqual((await gui({ mau }, 'x')).status, 404);
});

test('[QC-X7] PUT: quy_cach_ct của hàng — giá trị quá dài / mã sai → 400', async (t) => {
  const { url } = chay(t);
  const gui = (qc) => fetch(url, { method: 'PUT', headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ he_sinh_thai_id: HST, cong_ty_id: CT, ds: [{ ma: 'A', ten: 'x', quy_cach_ct: qc }] }) });
  assert.strictEqual((await gui({ cao: 810 })).status, 200);
  assert.strictEqual((await gui(null)).status, 200);
  assert.strictEqual((await gui({ mau: 'a'.repeat(101) })).status, 400);
  assert.strictEqual((await gui({ 'Cao m': 1 })).status, 400);
});
