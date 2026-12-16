// Chạy: node --test frontend/src/lib/hopDongGhiMong.test.js   (T-448/T-454 K13 lát 1)
// Hợp đồng THẬT giữa giao diện và backend Móng: lệnh do frontend/src/lib/lenhGhi.js dựng được gửi vào ĐÚNG các router của backend
// (bangLuong, phanQuyen, nhanVien) với CSDL giả (chỉ ghi lại tên hàm + tham số); không gọi Supabase nào.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { taoBoGhi } from './cuaGhi.js';
import {
  guiGhi, hopLeLyDo, lenhChotKy, lenhKhoaTaiKhoan, lenhLuuMaTran, lenhMoChotKy, lenhQuyenRieng, lenhSuaPhieu, lenhTaoVaiTro, lenhTinhLuong, lenhXoaVaiTro,
} from './lenhGhi.js';

Object.assign(process.env, { SUPABASE_URL: 'http://127.0.0.1:9', SUPABASE_PUBLISHABLE_KEY: 'khoa-gia' });
const bk = createRequire(new URL('../../../backend/package.json', import.meta.url));
const express = bk('express');

const CT = '10000000-0000-0000-0000-000000000001';
const KY = '50000000-0000-0000-0000-000000000001';
const PHIEU = '50000000-0000-0000-0000-000000000002';
const NV = '60000000-0000-0000-0000-000000000001';
const HST = '70000000-0000-0000-0000-000000000001';
const LY = 'Cập nhật theo quyết định mới';

/** Máy chủ thật (router thật) + CSDL giả. `rpc(ten, tham)` trả { data } hoặc { error }. */
async function moMay(t, rpc = () => ({ data: { id: 'x', version: 2 } })) {
  const goi = [];
  const db = {
    rpc: (ten, tham) => { goi.push([ten, tham]); return Promise.resolve(rpc(ten, tham)); },
    from: () => { const q = { select: () => q, eq: () => q, maybeSingle: () => Promise.resolve({ data: { id: NV, email: 'a@b.c', auth_user_id: null, trang_thai: 'dang_lam' } }) }; return q; },
  };
  const app = express();
  app.use(express.json());
  app.use((req, _res, next) => { req.db = db; next(); });
  app.use('/api/bang-luong', bk('./src/routes/bangLuong'));
  app.use('/api/phan-quyen', bk('./src/routes/phanQuyen'));
  app.use('/api/nhan-vien', bk('./src/routes/nhanVien'));
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}/api`;
  // "api" giả có cùng dáng axios.request: lỗi có .response.{status,data}
  const api = { request: async ({ method, url, data }) => {
    const r = await fetch(goc + url, { method: method.toUpperCase(), headers: { 'content-type': 'application/json' }, body: data === undefined ? undefined : JSON.stringify(data) });
    const body = await r.json().catch(() => ({}));
    if (!r.ok) throw Object.assign(new Error(`HTTP ${r.status}`), { response: { status: r.status, data: body }, request: {} });
    return { status: r.status, data: body };
  } };
  return { goc, api, goi };
}
const thuLai = async (api, ghi, build, tham) => guiGhi(ghi, api, build, tham);

test('KHÔNG đổi: body cũ của main (không request_id / version / ly_do) bị backend Móng trả 400 — đây là lỗi người dùng đang gặp', async (t) => {
  const { goc, goi } = await moMay(t);
  const gui = (url, method, body) => fetch(goc + url, { method, headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) }).then((r) => r.status);
  assert.equal(await gui('/bang-luong/tinh', 'POST', { cong_ty_id: CT, thang: '2026-10' }), 400);
  assert.equal(await gui(`/bang-luong/phieu/${PHIEU}`, 'PATCH', { thuong: 1000 }), 400);
  assert.equal(await gui(`/bang-luong/${KY}/chot`, 'POST', {}), 400);
  assert.equal(await gui(`/bang-luong/${KY}/mo-chot`, 'POST', { ly_do: LY }), 400);
  assert.equal(await gui(`/phan-quyen/${HST}/nhan_su/quyen`, 'PUT', { quyen: {} }), 400);
  assert.equal(await gui(`/phan-quyen/${HST}`, 'POST', { ma: 'ke_toan', ten: 'Kế toán' }), 400);
  assert.equal(await gui(`/phan-quyen/${HST}/ke_toan`, 'DELETE', {}), 400);
  assert.equal(await gui(`/nhan-vien/${NV}/quyen-rieng`, 'PUT', { cong_ty_id: CT, quyen: {} }), 400);
  assert.equal(await gui(`/nhan-vien/${NV}/khoa`, 'POST', { khoa: true }), 400);
  assert.equal(goi.length, 0, 'không hàm SQL nào được gọi');
});

test('tính lương: gửi request_id + version kỳ (null khi kỳ chưa có) + lay_lai_ho_so; hàm SQL nhận đúng tham số', async (t) => {
  const { api, goi } = await moMay(t);
  const ghi = taoBoGhi();
  await thuLai(api, ghi, lenhTinhLuong, { congTyId: CT, thang: '2026-10', ky: null });
  await thuLai(api, ghi, lenhTinhLuong, { congTyId: CT, thang: '2026-10', ky: { version: 4 }, layLai: true });
  assert.equal(goi[0][0], 'tinh_ky_luong');
  assert.equal(goi[0][1].p_version, null); assert.equal(goi[0][1].p_cong_ty, CT); assert.equal(goi[0][1].p_thang, '2026-10-01');
  assert.match(goi[0][1].p_request_id, /^[0-9a-f-]{36}$/); assert.equal(goi[0][1].p_lay_lai_ho_so, false);
  assert.equal(goi[1][1].p_version, 4); assert.equal(goi[1][1].p_lay_lai_ho_so, true);
});

test('sửa phiếu lương: version của PHIẾU, chỉ các trường số + request_id', async (t) => {
  const { api, goi } = await moMay(t);
  await thuLai(api, taoBoGhi(), lenhSuaPhieu, { id: PHIEU, version: 3, thayDoi: { thuong: 500000 } });
  assert.equal(goi[0][0], 'sua_phieu_luong');
  assert.equal(goi[0][1].p_version, 3); assert.equal(goi[0][1].p_id, PHIEU); assert.deepEqual(goi[0][1].p_du_lieu, { thuong: 500000 });
});

test('chốt kỳ: request_id + version kỳ; mở chốt: thêm lý do (>= 5 ký tự)', async (t) => {
  const { api, goi } = await moMay(t);
  const ghi = taoBoGhi();
  await thuLai(api, ghi, lenhChotKy, { id: KY, version: 5 });
  await thuLai(api, ghi, lenhMoChotKy, { id: KY, version: 6, lyDo: '  Sửa khoản thưởng  ' });
  assert.deepEqual([goi[0][0], goi[0][1].p_version, goi[0][1].p_ky], ['chot_ky_luong', 5, KY]);
  assert.deepEqual([goi[1][0], goi[1][1].p_version, goi[1][1].p_ly_do], ['mo_chot_ky_luong', 6, 'Sửa khoản thưởng']);
  assert.equal(hopLeLyDo('abcd'), false); assert.equal(hopLeLyDo('  abcd '), false); assert.equal(hopLeLyDo('abcde'), true);
});

test('lưu ma trận quyền của vai: ly_do + request_id + version ma trận', async (t) => {
  const { api, goi } = await moMay(t);
  await thuLai(api, taoBoGhi(), lenhLuuMaTran, { hst: HST, ma: 'nhan_su', quyen: { 'crm.xem': 'cong_ty' }, lyDo: LY, version: 9 });
  assert.equal(goi[0][0], 'dat_quyen_vai_tro');
  assert.deepEqual([goi[0][1].p_version, goi[0][1].p_ma, goi[0][1].p_ly_do], [9, 'nhan_su', LY]);
  assert.deepEqual(goi[0][1].p_quyen, { 'crm.xem': 'cong_ty' });
});

test('vai trò: tạo (có nhân bản + phân hệ) và xoá gửi ly_do + request_id + version; version 0 (HST chưa có phiên bản) được nhận', async (t) => {
  const { api, goi } = await moMay(t, (ten) => (ten === 'dat_phan_he_vai_tro' ? { data: null } : { data: { id: HST, version: 1 } }));
  const ghi = taoBoGhi();
  await thuLai(api, ghi, lenhTaoVaiTro, { hst: HST, form: { ma: 'ke_toan', ten: 'Kế toán', mo_ta: '', chep_tu: '', phan_he: 'ke_toan' }, lyDo: LY, version: 0 });
  await thuLai(api, ghi, lenhXoaVaiTro, { hst: HST, ma: 'ke_toan', lyDo: LY, version: 3 });
  const ten = goi.map((g) => g[0]);
  assert.deepEqual(ten, ['luu_vai_tro', 'dat_phan_he_vai_tro', 'xoa_vai_tro']);
  assert.deepEqual([goi[0][1].p_version, goi[0][1].p_ly_do, goi[0][1].p_tao_moi], [0, LY, true]);
  assert.deepEqual([goi[2][1].p_version, goi[2][1].p_ly_do, goi[2][1].p_ma], [3, LY, 'ke_toan']);
});

test('tạo vai bằng cách nhân bản: cửa ghi thứ hai nhận version trả về của cửa thứ nhất', async (t) => {
  const { api, goi } = await moMay(t, (ten) => (ten === 'luu_vai_tro' ? { data: { id: HST, version: 11 } } : { data: { id: HST, version: 12 } }));
  await thuLai(api, taoBoGhi(), lenhTaoVaiTro, { hst: HST, form: { ma: 'ban_sao', ten: 'Bản sao', mo_ta: '', chep_tu: 'nhan_su' }, lyDo: LY, version: 10 });
  assert.equal(goi[0][1].p_version, 10); assert.equal(goi[1][0], 'dat_quyen_vai_tro'); assert.equal(goi[1][1].p_version, 11);
});

test('quyền riêng: version = version MA TRẬN (không phải của hồ sơ) + ly_do + request_id', async (t) => {
  const { api, goi } = await moMay(t);
  await thuLai(api, taoBoGhi(), lenhQuyenRieng, { nvId: NV, congTyId: CT, quyen: { 'crm.xem': null }, lyDo: LY, version: 4 });
  assert.equal(goi[0][0], 'dat_quyen_rieng');
  assert.deepEqual([goi[0][1].p_nv, goi[0][1].p_cong_ty, goi[0][1].p_version, goi[0][1].p_ly_do], [NV, CT, 4, LY]);
});

test('khoá / mở khoá tài khoản: gửi khoa + ly_do; trả 202 cho_duyet (cần người thứ hai), không phải "đã khoá"', async (t) => {
  const { api, goi } = await moMay(t, (ten) => (ten === 'co_the_quan_ly_tai_khoan' ? { data: true } : { data: 'de-nghi-1' }));
  const kq = await guiGhi(taoBoGhi(), api, lenhKhoaTaiKhoan, { nvId: NV, khoa: true, lyDo: ' Nghi bị chiếm tài khoản ' });
  assert.equal(kq.status, 202); assert.equal(kq.data.cho_duyet, true);
  const dn = goi.find((g) => g[0] === 'de_nghi_khoa_tai_khoan');
  assert.deepEqual(dn[1], { p_nv: NV, p_khoa: true, p_ly_do: 'Nghi bị chiếm tài khoản' });
});

test('503 giữa chừng: gửi lại BẰNG ĐÚNG request_id cũ (máy chủ nhận ra bản lặp), thành công thì bỏ mã', async (t) => {
  let lan = 0;
  const { api, goi } = await moMay(t, () => (++lan === 1 ? { error: { code: '40001', message: 'could not serialize' } } : { data: { id: KY, version: 6 } }));
  const ghi = taoBoGhi();
  await assert.rejects(() => guiGhi(ghi, api, lenhChotKy, { id: KY, version: 5 }), (e) => e.response.status === 503 && e.response.data.ma === 'THU_LAI_SAU');
  await guiGhi(ghi, api, lenhChotKy, { id: KY, version: 5 });
  assert.equal(goi.length, 2);
  assert.equal(goi[0][1].p_request_id, goi[1][1].p_request_id, 'cùng mã khi thử lại');
  await guiGhi(ghi, api, lenhChotKy, { id: KY, version: 6 });
  assert.notEqual(goi[2][1].p_request_id, goi[1][1].p_request_id, 'ý định mới → mã mới');
});

test('409 lệch phiên bản: máy chủ trả ma LECH_PHIEN_BAN; sau đó gửi lại là ý định mới (request_id mới)', async (t) => {
  let lan = 0;
  const { api, goi } = await moMay(t, () => (++lan === 1 ? { error: { code: 'PT409', message: 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại', hint: 'LECH_PHIEN_BAN' } } : { data: { id: HST, version: 8 } }));
  const ghi = taoBoGhi();
  const tham = { hst: HST, ma: 'nhan_su', quyen: {}, lyDo: LY, version: 7 };
  await assert.rejects(() => guiGhi(ghi, api, lenhLuuMaTran, tham), (e) => e.response.status === 409 && e.response.data.ma === 'LECH_PHIEN_BAN');
  await guiGhi(ghi, api, lenhLuuMaTran, { ...tham, version: 8 });
  assert.notEqual(goi[0][1].p_request_id, goi[1][1].p_request_id);
});
