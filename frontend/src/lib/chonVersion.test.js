// Chạy: node --test frontend/src/lib/chonVersion.test.js
// K13 lát 1 (soát vòng 1): chỗ DỄ SAI NHẤT là màn chọn version nào gửi lên — tách thành hàm thuần để test.
import test from 'node:test';
import assert from 'node:assert/strict';
import { versionCuaPhieu, versionKy, versionMaTran } from './chonVersion.js';
import { lenhChotKy, lenhLuuMaTran, lenhMoChotKy, lenhQuyenRieng, lenhSuaPhieu, lenhTinhLuong } from './lenhGhi.js';

const ky = { id: 'ky1', version: 7 };
const ds = [{ id: 'p1', version: 2 }, { id: 'p2', version: 0 }];

test('sửa phiếu dùng version của PHIẾU, không phải của kỳ; phiếu version 0 vẫn là 0', () => {
  assert.equal(versionCuaPhieu(ds, 'p1'), 2);
  assert.equal(versionCuaPhieu(ds, 'p2'), 0);
  assert.equal(lenhSuaPhieu({ id: 'p1', version: versionCuaPhieu(ds, 'p1'), thayDoi: { thuong: 1 } }, 'r').data.version, 2);
});

test('phiếu không còn trong danh sách (đã tải lại): version null để backend báo lỗi rõ, KHÔNG lấy nhầm version kỳ', () => {
  assert.equal(versionCuaPhieu(ds, 'khong-co'), null);
  assert.equal(versionCuaPhieu(undefined, 'p1'), null);
});

test('tính / chốt / mở chốt dùng version của KỲ; kỳ chưa có thì null', () => {
  assert.equal(versionKy(ky), 7); assert.equal(versionKy(null), null); assert.equal(versionKy({ version: 0 }), 0);
  assert.equal(lenhChotKy({ id: ky.id, version: versionKy(ky) }, 'r').data.version, 7);
  assert.equal(lenhMoChotKy({ id: ky.id, version: versionKy(ky), lyDo: 'sai số công' }, 'r').data.version, 7);
  assert.equal(lenhTinhLuong({ congTyId: 'c', thang: '2026-12', ky: null }, 'r').data.version, null);
});

test('ma trận / vai trò / quyền riêng dùng version ma trận của HST; chưa đọc được thì null (nút khoá)', () => {
  assert.equal(versionMaTran({ version: 4 }), 4); assert.equal(versionMaTran({ version: 0 }), 0);
  assert.equal(versionMaTran({}), null); assert.equal(versionMaTran(null), null);
  assert.equal(lenhLuuMaTran({ hst: 'h', ma: 'nhan_su', quyen: {}, lyDo: 'đổi quyền', version: versionMaTran({ version: 4 }) }, 'r').data.version, 4);
  assert.equal(lenhQuyenRieng({ nvId: 'n', congTyId: 'c', quyen: {}, lyDo: 'cấp thêm', version: versionMaTran({ version: 4 }) }, 'r').data.version, 4);
});
