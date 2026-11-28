// Chạy: node --test frontend/src/lib/keHoachSx.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { lichLui } from './keHoachSx.js';

test('lịch lùi từ ngày lắp: bỏ cột chưa cài số ngày, đánh dấu hạn đã qua', () => {
  const buoc = [{ ten: 'Tiếp nhận', so_ngay_truoc_lap: 10 }, { ten: 'Duyệt', so_ngay_truoc_lap: null }, { ten: 'Gia công', so_ngay_truoc_lap: 4 }, { ten: 'Đóng gói', so_ngay_truoc_lap: 0 }];
  assert.deepEqual(lichLui(buoc, '2027-03-05', '2027-02-24'), [
    { ten: 'Tiếp nhận', so_ngay: 10, ngay: '2027-02-23', daQua: true },
    { ten: 'Gia công', so_ngay: 4, ngay: '2027-03-01', daQua: false },
    { ten: 'Đóng gói', so_ngay: 0, ngay: '2027-03-05', daQua: false },
  ]);
  assert.deepEqual(lichLui(buoc, '', '2027-02-24'), [], 'chưa có ngày lắp');
});
