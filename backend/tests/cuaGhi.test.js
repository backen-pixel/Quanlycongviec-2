// T-454 K7 — Bước 1 Móng — ADR-QLCV2-02 §5.1: cửa ghi chuẩn. Bảng mã T-453b (12.2) + route lương gửi request_id / version.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const { doiLoi, LOI_CHUNG } = require('../src/helpers/loiSupabase');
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

test('đổi từ 500: P0002 (579:183) → 404, 22023 (583:40) → 400, giữ câu tiếng Việt', () => {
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
  assert.deepStrictEqual(doiLoi({ code: 'XX000', message: 'Kết quả cửa ghi sai khuôn', hint: 'LECH_PHIEN_BAN' }), { status: 500, loi: LOI_CHUNG, ma: 'LOI_MAY_CHU' });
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

// ═════════════ K7b: 4 cửa ma trận quyền ═════════════
const { requestIdCon } = require('../src/helpers/cuaGhi');
const HST = '30000000-0000-0000-0000-000000000001';
const NV = '20000000-0000-0000-0000-000000000001';

// db giả: rpc theo hàm; from(bảng) trả chuỗi gọi được mọi phương thức, await ra dữ liệu của bảng
async function moMayMaTran(t, rpc, bang = {}) {
  const goi = [];
  const chuoi = (ten) => new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok(bang[ten] || { data: [] }) : () => chuoi(ten)) });
  const db = { rpc: (ten, tham) => { goi.push([ten, tham]); return Promise.resolve(rpc(ten, tham)); }, from: (ten) => chuoi(ten) };
  const app = express();
  app.use(express.json());
  app.use((req, _res, next) => { req.db = db; next(); });
  app.use('/api/phan-quyen', require('../src/routes/phanQuyen'));
  app.use('/api/nhan-vien', require('../src/routes/nhanVien'));
  const may = app.listen(0);
  t.after(() => may.close());
  return { url: `http://127.0.0.1:${may.address().port}/api`, goi };
}

test('K7b: 4 nút ma trận thiếu request_id / version → 400, không gọi SQL', async (t) => {
  const { url, goi } = await moMayMaTran(t, () => ({ data: null }));
  const ly_do = 'Đổi quyền theo yêu cầu';
  for (const [duong, method, body] of [[`/phan-quyen/${HST}/nhan_su/quyen`, 'PUT', { quyen: {}, ly_do, version: 2 }],
    [`/phan-quyen/${HST}/nhan_su`, 'PATCH', { ten: 'Nhân sự', ly_do, request_id: R }],
    [`/phan-quyen/${HST}/ke_toan`, 'DELETE', { ly_do, version: 2 }],
    [`/phan-quyen/${HST}`, 'POST', { ma: 'ke_toan', ten: 'Kế toán', ly_do, request_id: R }],
    [`/nhan-vien/${NV}/quyen-rieng`, 'PUT', { cong_ty_id: CT, quyen: {}, ly_do, version: 2 }]]) {
    const r = await gui(`${url}${duong}`, method, body);
    assert.strictEqual(r.status, 400, `${method} ${duong}`);
    assert.match((await r.json()).ma, /^THIEU_(REQUEST_ID|PHIEN_BAN)$/);
  }
  assert.strictEqual(goi.length, 0);
});

test('K7b: thêm vai trò + chép quyền → 2 cửa, request_id con tất định, version nối tiếp; gửi lại cùng request_id ra cùng tham số', async (t) => {
  const { url, goi } = await moMayMaTran(t, (ten) => ({ data: { id: HST, version: ten === 'luu_vai_tro' ? 7 : 8, trang_thai: 'da_luu', lap_lai: false } }),
    { vai_tro_quyen: { data: [{ quyen: 'crm.xem', pham_vi: 'cong_ty' }] } });
  const body = { ma: 'ke_toan', ten: 'Kế toán', chep_tu: 'nhan_su', ly_do: 'Thêm vai trò kế toán', request_id: R, version: 6 };
  const r = await gui(`${url}/phan-quyen/${HST}`, 'POST', body);
  assert.strictEqual(r.status, 201);
  assert.strictEqual((await r.json()).version, 8);
  await gui(`${url}/phan-quyen/${HST}`, 'POST', body);
  assert.deepStrictEqual(goi.slice(0, 2), [
    ['luu_vai_tro', { p_request_id: R, p_hst: HST, p_version: 6, p_ma: 'ke_toan', p_ten: 'Kế toán', p_mo_ta: null, p_ly_do: 'Thêm vai trò kế toán', p_tao_moi: true }],
    ['dat_quyen_vai_tro', { p_request_id: requestIdCon(R, 'chep_tu'), p_hst: HST, p_version: 7, p_ma: 'ke_toan', p_quyen: { 'crm.xem': 'cong_ty' },
      p_ly_do: 'Thêm vai trò kế toán' }],
  ]);
  assert.deepStrictEqual(goi.slice(2), goi.slice(0, 2), 'gửi lại: cùng request_id ở cả hai cửa');
  assert.match(requestIdCon(R, 'chep_tu'), /^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}$/);
  assert.notStrictEqual(requestIdCon(R, 'chep_tu'), R);
});

test('K7b: PT409 → 409 LECH_PHIEN_BAN; mã vai trò đã có → 409 TRUNG; quyền riêng truyền request_id + version', async (t) => {
  const { url, goi } = await moMayMaTran(t, (ten) => (ten === 'dat_quyen_vai_tro'
    ? { error: { code: 'PT409', message: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', hint: 'LECH_PHIEN_BAN' } }
    : ten === 'luu_vai_tro' ? { error: { code: '23505', message: 'Mã vai trò đã tồn tại', hint: 'TRUNG' } }
      : { data: { id: HST, version: 5, trang_thai: 'da_luu', lap_lai: false } }));
  let r = await gui(`${url}/phan-quyen/${HST}/nhan_su/quyen`, 'PUT', { quyen: {}, ly_do: 'Đổi quyền theo yêu cầu', request_id: R, version: 1 });
  assert.strictEqual(r.status, 409); assert.strictEqual((await r.json()).ma, 'LECH_PHIEN_BAN');
  r = await gui(`${url}/phan-quyen/${HST}`, 'POST', { ma: 'ke_toan', ten: 'Kế toán', ly_do: 'Thêm vai trò kế toán', request_id: R, version: 4 });
  assert.strictEqual(r.status, 409); assert.strictEqual((await r.json()).ma, 'TRUNG');
  r = await gui(`${url}/nhan-vien/${NV}/quyen-rieng`, 'PUT', { cong_ty_id: CT, quyen: { 'crm.xem': null }, ly_do: 'Bớt quyền CRM', request_id: R, version: 4 });
  assert.strictEqual(r.status, 200); assert.strictEqual((await r.json()).version, 5);
  assert.deepStrictEqual(goi.at(-1), ['dat_quyen_rieng', { p_request_id: R, p_nv: NV, p_cong_ty: CT, p_version: 4, p_quyen: { 'crm.xem': null },
    p_ly_do: 'Bớt quyền CRM' }]);
});

test('K7b: GET /phan-quyen trả version ma trận', async (t) => {
  const { url } = await moMayMaTran(t, () => ({ data: null }), { ma_tran_phien_ban: { data: [{ so_phien_ban: 9 }] } });
  assert.strictEqual((await (await gui(`${url}/phan-quyen?he_sinh_thai_id=${HST}`, 'GET')).json()).version, 9);
});

// ═════════════ Soát vòng 1: hạn theo thao tác (N4), 400 sớm có ma (N9) ═════════════
test('goiCuaGhi: tinh_ky_luong hạn 60 giây, thao tác khác 10 giây; truyền ms thì theo ms', async (t) => {
  const han = [];
  const goc = AbortSignal.timeout;
  AbortSignal.timeout = (ms) => { han.push(ms); return goc.call(AbortSignal, ms); };
  t.after(() => { AbortSignal.timeout = goc; });
  const db = { rpc: () => ({ abortSignal: () => Promise.resolve({ data: 1 }) }) };
  await goiCuaGhi(db, 'tinh_ky_luong', {});
  await goiCuaGhi(db, 'chot_ky_luong', {});
  await goiCuaGhi(db, 'chot_ky_luong', {}, 1234);
  assert.deepStrictEqual(han, [60000, 10000, 1234]);
});

test('400 sớm của cửa ghi có ma KHONG_HOP_LE', async (t) => {
  const { url, goi } = await moMay(t, () => ({ data: null }));
  for (const [duong, method, body] of [[`/bang-luong/tinh`, 'POST', { thang: '2026-10', request_id: R, version: null }],
    [`/bang-luong/phieu/${PHIEU}`, 'PATCH', { thuong: -1, request_id: R, version: 1 }],
    [`/bang-luong/${KY}/mo-chot`, 'POST', { ly_do: 'abc', request_id: R, version: 1 }]]) {
    const r = await gui(`${url}${duong}`, method, body);
    assert.strictEqual(r.status, 400, duong);
    assert.strictEqual((await r.json()).ma, 'KHONG_HOP_LE', duong);
  }
  assert.strictEqual(goi.length, 0);
});

// ═════════════ Soát K7b B1 + K7 K7-1 ═════════════
test('57014 (statement_timeout cắt câu lệnh) → 503 THU_LAI_SAU, không 500', () => {
  assert.deepStrictEqual(doiLoi({ code: '57014', message: 'canceling statement due to statement timeout' }),
    { status: 503, loi: 'Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.', ma: 'THU_LAI_SAU' });
});

test('GET /phan-quyen: đọc version TRƯỚC ma trận — người khác đổi xen giữa thì version trả về là bản cũ (lưu sau ra 409, không ghi đè)', async (t) => {
  const trang = { v: 5 };
  // đọc vai_tro_quyen xong thì "người B commit": phiên bản lên 6 (thứ tự xấu: dữ liệu cũ đã đọc, version đọc sau sẽ là 6)
  const ket = (ten) => {
    if (ten === 'ma_tran_phien_ban') return { data: [{ so_phien_ban: trang.v }] };
    if (ten === 'vai_tro_quyen') { const kq = { data: [{ vai_tro: 'nhan_su', quyen: 'crm.xem', pham_vi: 'cong_ty' }] }; trang.v = 6; return kq; }
    if (ten === 'vai_tro') return { data: [{ ma: 'nhan_su', ten: 'Nhân sự' }] };
    return { data: [] };
  };
  const chuoi = (ten) => new Proxy({}, { get: (_o, k) => (k === 'then' ? (ok) => ok(ket(ten)) : () => chuoi(ten)) });
  const app = express();
  app.use((req, _res, next) => { req.db = { from: chuoi }; next(); });
  app.use('/api/phan-quyen', require('../src/routes/phanQuyen'));
  const may = app.listen(0);
  t.after(() => may.close());
  const j = await (await fetch(`http://127.0.0.1:${may.address().port}/api/phan-quyen?he_sinh_thai_id=${HST}`)).json();
  assert.deepStrictEqual(j.vai_tro[0].quyen, { 'crm.xem': 'cong_ty' });
  assert.strictEqual(j.version, 5, 'version phải là bản đọc trước dữ liệu');
});
