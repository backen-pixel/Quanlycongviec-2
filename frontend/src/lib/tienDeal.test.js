// Chạy: node --test frontend/src/lib/tienDeal.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { gopCongNo, soHoaDonChinh, trungKhoanThu, trungPhatSinh } from './tienDeal.js';

test('trungKhoanThu: cùng số tiền + ngày + hình thức trên deal (mọi hoá đơn)', () => {
  const thu = [{ id: 1, hoa_don: 'HĐ-1', so_tien: 5000000, ngay: '2026-12-04', hinh_thuc: 'chuyen_khoan' }];
  assert.equal(trungKhoanThu(thu, { so_tien: '5000000', ngay: '2026-12-04', hinh_thuc: 'chuyen_khoan' })?.id, 1);
  assert.equal(trungKhoanThu(thu, { so_tien: 5000000, ngay: '2026-12-04', hinh_thuc: 'tien_mat' }), undefined);
  assert.equal(trungKhoanThu(thu, { so_tien: 5000000, ngay: '2026-12-05', hinh_thuc: 'chuyen_khoan' }), undefined);
  assert.equal(trungKhoanThu(thu, { so_tien: 4000000, ngay: '2026-12-04', hinh_thuc: 'chuyen_khoan' }), undefined);
  assert.equal(trungKhoanThu(undefined, { so_tien: 1, ngay: '2026-12-04', hinh_thuc: 'khac' }), undefined);
  assert.equal(trungKhoanThu([{ ...thu[0], da_dao: true }], { so_tien: 5000000, ngay: '2026-12-04', hinh_thuc: 'chuyen_khoan' }), undefined);   // 560
});

test('gopCongNo: một dòng một deal, cộng hoá đơn giảm âm, hạn sớm nhất còn nợ, quá hạn, nợ nhiều trước', () => {
  const ds = [
    { id: 'h1', ban_ghi_id: 'A', tieu_de: 'Bếp A', tong_tien: '11000000', con_no: '8000000', han: '2026-12-10' },
    { id: 'h2', ban_ghi_id: 'A', tieu_de: 'Bếp A', tong_tien: '-2000000', con_no: '-2000000', han: null },
    { id: 'h3', ban_ghi_id: 'A', tieu_de: 'Bếp A', tong_tien: '3000000', con_no: '3000000', han: '2026-12-01' },
    { id: 'h4', ban_ghi_id: 'B', tieu_de: 'Tủ B', tong_tien: '20000000', con_no: '20000000', han: null },
  ];
  const [b, a] = gopCongNo(ds, '2026-12-04');
  assert.deepEqual([b.ban_ghi_id, b.con_no, b.han, b.qua_han], ['B', 20000000, null, false]);
  assert.deepEqual([a.ban_ghi_id, a.hd.length, a.tong, a.con_no, a.han, a.qua_han], ['A', 3, 12000000, 9000000, '2026-12-01', true]);
  assert.deepEqual(gopCongNo([], '2026-12-04'), []);
  assert.equal(a.so_qua, 3000000, 'quá hạn theo hạn hoá đơn');
});

test('gopCongNo 533: hoá đơn không hạn nhưng đợt quá hạn → quá hạn theo đợt, hạn = hạn đợt', () => {
  const ds = [{ id: 'h1', ban_ghi_id: 'A', tong_tien: '50000000', con_no: '35000000', han: null, dot_han: '2026-11-25', dot_qua_han: '20000000' },
    { id: 'h2', ban_ghi_id: 'A', tong_tien: '-5000000', con_no: '-5000000', han: null, dot_han: '2026-11-25', dot_qua_han: '20000000' }];
  const [a] = gopCongNo(ds, '2026-12-05');
  assert.deepEqual([a.con_no, a.han, a.qua_han, a.so_qua], [30000000, '2026-11-25', true, 20000000]);
  const [b] = gopCongNo([{ ...ds[0], con_no: '10000000', dot_qua_han: '20000000' }], '2026-12-05');
  assert.equal(b.so_qua, 10000000, 'không quá số còn nợ');
  const [c] = gopCongNo([{ ...ds[0], dot_han: '2026-12-25', dot_qua_han: '0' }], '2026-12-05');
  assert.deepEqual([c.han, c.qua_han, c.so_qua], ['2026-12-25', false, 0]);
});

test('soHoaDonChinh: chỉ hoá đơn chưa huỷ lập từ đơn', () => {
  assert.equal(soHoaDonChinh([
    { loai: 'hoa_don', trang_thai: 'chua_thu', goc_id: 'd1' }, { loai: 'hoa_don', trang_thai: 'huy', goc_id: 'd2' },
    { loai: 'hoa_don', trang_thai: 'chua_thu', goc_id: null }, { loai: 'don_hang', trang_thai: 'moi', goc_id: 'b1' },
    { loai: 'hoa_don', trang_thai: 'da_thu', goc_id: 'd3' }]), 2);
});

test('trungPhatSinh: cùng loại + ngày + số tiền có dấu', () => {
  const ds = [{ id: 1, loai: 'Cẩu', ngay: '2026-12-04', so_tien: 2000000 }, { id: 2, loai: 'Bớt', ngay: '2026-12-04', so_tien: -500000 },
    { id: 3, loai: 'Đổi màu', ngay: '2026-12-04', so_tien: null }];
  assert.equal(trungPhatSinh(ds, { loai: 'Cẩu', ngay: '2026-12-04', so_tien: '2000000' })?.id, 1);
  assert.equal(trungPhatSinh(ds, { loai: 'Bớt', ngay: '2026-12-04', so_tien: 500000, giam: true })?.id, 2);
  assert.equal(trungPhatSinh(ds, { loai: 'Đổi màu', ngay: '2026-12-04' })?.id, 3);
  assert.equal(trungPhatSinh(ds, { loai: 'Cẩu', ngay: '2026-12-05', so_tien: 2000000 }), undefined);
  assert.equal(trungPhatSinh(ds, { loai: 'Cẩu', ngay: '2026-12-04', so_tien: 2100000 }), undefined);
});
