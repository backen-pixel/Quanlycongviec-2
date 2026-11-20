// T-454 K7 — Bước 1 Móng — ADR-QLCV2-02 §5.1: cửa ghi chuẩn. Bảng mã T-453b (12.2) + route lương gửi request_id / version.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const { doiLoi } = require('../src/helpers/loiSupabase');
const { goiCuaGhi } = require('../src/helpers/cuaGhi');

const KY = '50000000-0000-0000-0000-000000000001';
const PHIEU = '50000000-0000-0000-0000-000000000002';
const CT = '10000000-0000-0000-0000-000000000001';
const R = '67000000-0000-4000-8000-000000000001';

test('bảng mã T-453b: PT409 / TB409 → 409 LECH_PHIEN_BAN, không lộ detail', () => {
  const pt = doiLoi({ code: 'PT409', message: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', hint: 'LECH_PHIEN_BAN', details: 'bí mật' });
  assert.deepStrictEqual(pt, { status: 409, loi: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', ma: 'LECH_PHIEN_BAN' });
  assert.deepStrictEqual(doiLoi({ code: 'TB409', message: 'x' }), { status: 409, loi: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', ma: 'LECH_PHIEN_BAN' });
});

test('bảng mã T-453b: 55000 → 409, mã theo HINT (REQUEST_DA_DUNG) hoặc mặc định', () => {
  assert.deepStrictEqual(doiLoi({ code: '55000', message: 'Mã yêu cầu này đã dùng cho một thao tác khác — tải lại rồi thử lại', hint: 'REQUEST_DA_DUNG' }),
    { status: 409, loi: 'Mã yêu cầu này đã dùng cho một thao tác khác — tải lại rồi thử lại', ma: 'REQUEST_DA_DUNG' });
  assert.strictEqual(doiLoi({ code: '55000', message: 'x' }).ma, 'TRANG_THAI_KHONG_CHO_PHEP');
});

test('đổi từ 500: P0002 (351:183) → 404, 22023 (355:40) → 400, giữ câu tiếng Việt', () => {
  assert.deepStrictEqual(doiLoi({ code: 'P0002', message: 'Không tìm thấy nhân viên' }), { status: 404, loi: 'Không tìm thấy nhân viên', ma: 'KHONG_TIM_THAY' });
  assert.deepStrictEqual(doiLoi({ code: '22023', message: 'Hạn mức AI phải từ 0 đến 1.000.000.000 token' }),
    { status: 400, loi: 'Hạn mức AI phải từ 0 đến 1.000.000.000 token', ma: 'DAU_VAO_SAI' });
});

test('PT503 / 40001 / 40P01 / hết đồng hồ chặn → 503; mã lạ → 500 LOI_MAY_CHU', () => {
  assert.deepStrictEqual(doiLoi({ code: 'PT503', message: 'Chưa cấu hình xong' }), { status: 503, loi: 'Chưa cấu hình xong', ma: 'CHUA_SAN_SANG' });
  assert.strictEqual(doiLoi({ code: '40001', message: 'could not serialize access' }).ma, 'THU_LAI_SAU');
  assert.strictEqual(doiLoi({ code: '40P01', message: 'deadlock detected' }).status, 503);
  assert.deepStrictEqual(doiLoi({ code: '', message: 'TimeoutError: The operation was aborted due to timeout' }),
    { status: 503, loi: 'Máy chủ dữ liệu tạm thời không phản hồi, thử lại sau', ma: 'THU_LAI_SAU' });
  assert.deepStrictEqual(doiLoi({ code: 'XX000', message: 'Kết quả cửa ghi sai khuôn', hint: 'LECH_PHIEN_BAN' }), { status: 500, loi: 'Lỗi máy chủ', ma: 'LOI_MAY_CHU' });
});

test('HINT sai mẫu không thành mã; 42501 CHUA_DANG_NHAP giữ', () => {
  assert.strictEqual(doiLoi({ code: '42501', message: 'Bạn chưa đăng nhập', hint: 'CHUA_DANG_NHAP' }).ma, 'CHUA_DANG_NHAP');
  assert.strictEqual(doiLoi({ code: '42501', message: 'x', hint: 'thử lại nhé' }).ma, 'KHONG_QUYEN');
  assert.strictEqual(doiLoi({ code: '23505', message: 'dup' }).ma, 'TRUNG');
});

test('goiCuaGhi gắn đồng hồ chặn khi builder có abortSignal', async () => {
  let tin = null;
  const db = { rpc: () => ({ abortSignal: (s) => { tin = s; return Promise.resolve({ data: 1 }); } }) };
  assert.deepStrictEqual(await goiCuaGhi(db, 'x', {}), { data: 1 });
  assert.ok(tin instanceof AbortSignal);
});

async function moMay(t, rpc) {
  const goi = [];
  const db = { rpc: (ten, tham) => { goi.push([ten, tham]); return Promise.resolve(rpc(ten, tham)); } };
  const app = express();
  app.use(express.json());
  app.use((req, _res, next) => { req.db = db; next(); });
  app.use('/api/bang-luong', require('../src/routes/bangLuong'));
  app.use('/api', require('../src/routes/nhatKy'));
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}/api`, goi };
}
const gui = (url, method, body) => fetch(url, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

test('route lương: thiếu request_id / version → 400 có mã, không gọi hàm SQL', async (t) => {
  const { url, goi } = await moMay(t, () => ({ data: null }));
  let r = await gui(`${url}/bang-luong/${KY}/chot`, 'POST', { version: 2 });
  assert.strictEqual(r.status, 400); assert.strictEqual((await r.json()).ma, 'THIEU_REQUEST_ID');
  r = await gui(`${url}/bang-luong/${KY}/chot`, 'POST', { request_id: R });
  assert.strictEqual(r.status, 400); assert.strictEqual((await r.json()).ma, 'THIEU_PHIEN_BAN');
  r = await gui(`${url}/bang-luong/phieu/${PHIEU}`, 'PATCH', { thuong: 1, request_id: 'khong-phai-uuid', version: 1 });
  assert.strictEqual(r.status, 400); assert.strictEqual((await r.json()).ma, 'THIEU_REQUEST_ID');
  r = await gui(`${url}/bang-luong/${KY}/mo-chot`, 'POST', { ly_do: 'sửa khoản thưởng', request_id: R, version: null });
  assert.strictEqual(r.status, 400); assert.strictEqual((await r.json()).ma, 'THIEU_PHIEN_BAN');
  r = await gui(`${url}/bang-luong/tinh`, 'POST', { cong_ty_id: CT, thang: '2026-10', request_id: R });   // tính: version bắt buộc (null khi kỳ mới)
  assert.strictEqual(r.status, 400); assert.strictEqual((await r.json()).ma, 'THIEU_PHIEN_BAN');
  assert.strictEqual(goi.length, 0);
});

test('route lương: truyền request_id + version xuống hàm SQL, trả kết quả chuẩn', async (t) => {
  const kq = { id: KY, version: 3, trang_thai: 'da_chot', lap_lai: false };
  const { url, goi } = await moMay(t, () => ({ data: kq }));
  let r = await gui(`${url}/bang-luong/tinh`, 'POST', { cong_ty_id: CT, thang: '2026-10', request_id: R, version: null });
  assert.strictEqual(r.status, 200); assert.deepStrictEqual(await r.json(), kq);
  r = await gui(`${url}/bang-luong/phieu/${PHIEU}`, 'PATCH', { thuong: 1000000, request_id: R, version: 4 });
  assert.strictEqual(r.status, 200); assert.deepStrictEqual(await r.json(), { ok: true, ...kq });
  r = await gui(`${url}/bang-luong/${KY}/chot`, 'POST', { request_id: R, version: 2 });
  assert.strictEqual(r.status, 200);
  r = await gui(`${url}/bang-luong/${KY}/mo-chot`, 'POST', { ly_do: 'sửa khoản thưởng', request_id: R, version: 3 });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi, [
    ['tinh_ky_luong', { p_request_id: R, p_cong_ty: CT, p_thang: '2026-10-01', p_version: null, p_lay_lai_ho_so: false }],
    ['sua_phieu_luong', { p_request_id: R, p_id: PHIEU, p_version: 4, p_du_lieu: { thuong: 1000000 } }],   // request_id / version không lọt vào p_du_lieu
    ['chot_ky_luong', { p_request_id: R, p_ky: KY, p_version: 2 }],
    ['mo_chot_ky_luong', { p_request_id: R, p_ky: KY, p_version: 3, p_ly_do: 'sửa khoản thưởng' }],
  ]);
});

test('route lương: PT409 từ SQL → 409 LECH_PHIEN_BAN; gửi lại → 200 lap_lai', async (t) => {
  let lan = 0;
  const { url } = await moMay(t, () => (lan++ === 0
    ? { error: { code: 'PT409', message: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', hint: 'LECH_PHIEN_BAN', details: null } }
    : { data: { id: KY, version: 5, trang_thai: 'da_chot', lap_lai: true } }));
  let r = await gui(`${url}/bang-luong/${KY}/chot`, 'POST', { request_id: R, version: 1 });
  assert.strictEqual(r.status, 409);
  assert.deepStrictEqual(await r.json(), { loi: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', ma: 'LECH_PHIEN_BAN' });
  r = await gui(`${url}/bang-luong/${KY}/chot`, 'POST', { request_id: R, version: 4 });
  assert.strictEqual(r.status, 200); assert.strictEqual((await r.json()).lap_lai, true);
});

test('GET /yeu-cau-cua-toi: trần mặc định 25, tối đa 100, con trỏ', async (t) => {
  const { url, goi } = await moMay(t, () => ({ data: { du_lieu: [], con_nua: false, next: null } }));
  let r = await gui(`${url}/yeu-cau-cua-toi`, 'GET');
  assert.strictEqual(r.status, 200);
  r = await gui(`${url}/yeu-cau-cua-toi?gioi_han=101`, 'GET');
  assert.strictEqual(r.status, 400);
  r = await gui(`${url}/yeu-cau-cua-toi?gioi_han=2&sau_luc=2026-11-20T10:00:00.123456%2B00:00&sau_id=${R}`, 'GET');
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi, [
    ['yeu_cau_cua_toi', { p_gioi_han: 25, p_sau_luc: null, p_sau_id: null }],
    ['yeu_cau_cua_toi', { p_gioi_han: 2, p_sau_luc: '2026-11-20T10:00:00.123456+00:00', p_sau_id: R }],
  ]);
});
