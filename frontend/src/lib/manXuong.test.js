// Chạy: node --test frontend/src/lib/manXuong.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { mucThanhDay, nhacXuong, sauNgayLap } from './manXuong.js';

test('sau ngày lắp: chỉ thẻ đang mở có hạn > ngày lắp', () => {
  assert.equal(sauNgayLap({ han_chot: '2026-12-16', ngay_lap: '2026-12-14' }), true);
  assert.equal(sauNgayLap({ han_chot: '2026-12-14', ngay_lap: '2026-12-14' }), false, 'trùng ngày lắp không tính');
  assert.equal(sauNgayLap({ han_chot: '2026-12-16' }), false, 'chưa hẹn lắp');
  assert.equal(sauNgayLap({ han_chot: '2026-12-16', ngay_lap: '2026-12-14', ket_thuc_luc: 't' }), false, 'đã kết thúc');
});

test('nhắc xưởng: chờ tiếp nhận trước, rồi quá hạn (lâu nhất trước), mỗi thẻ một dòng', () => {
  const ds = [
    { id: 1, han_chot: '2026-12-01' },                                   // quá hạn
    { id: 2, tu_crm: true, han_chot: '2026-11-20' },                     // chờ nhận + quá hạn → chỉ "chờ nhận"
    { id: 3, han_chot: '2026-11-25' },                                   // quá hạn lâu hơn #1
    { id: 4, tu_crm: true, tiep_nhan_luc: 't', han_chot: '2026-12-10' }, // đã nhận, còn hạn
    { id: 5, tu_crm: true, ket_thuc_luc: 't' },                          // đã kết thúc
    { id: 6, han_chot: '2026-12-04' },                                   // hạn hôm nay: chưa quá
  ];
  const kq = nhacXuong(ds, '2026-12-04');
  assert.deepEqual(kq.map((b) => [b.id, b.ly_do]), [[2, 'cho_nhan'], [3, 'tre'], [1, 'tre']]);
  assert.deepEqual(nhacXuong(null, '2026-12-04'), []);
});

test('thanh dưới đáy: mục chính của phân hệ đang mở; ở App Hub phân hệ công việc đứng trước', () => {
  const ph = (ma, x = {}) => ({ ma, ten: ma, vao: `/${ma}`, icon: null, nhom: [], ...x });
  const sx = ph('m:san_xuat', { maModule: 'san_xuat', nhom: [{ muc: [
    { to: '/a', chinh: true }, { to: '/b' }, { to: '/c', chinh: true }, { nhan: 'x', chinh: true }, { to: '/d', chinh: true }, { to: '/e', chinh: true }] }] });
  assert.deepEqual(mucThanhDay([], sx).map((m) => m.to), ['/a', '/c', '/d'], 'bỏ mục không có đường dẫn, tối đa 3');
  const ds = [ph('nhan_su'), ph('du_an'), sx, ph('thu_mua_kho'), ph('he_thong')];
  assert.deepEqual(mucThanhDay(ds, null).map((m) => m.to), ['/du_an', '/m:san_xuat', '/nhan_su']);
});
