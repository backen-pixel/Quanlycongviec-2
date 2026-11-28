// Chạy: node --test frontend/src/lib/keHoachSx.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { lichCongDoan, lichLui } from './keHoachSx.js';

test('lịch công đoạn của thẻ: cột qua = xong, đang đứng tô, hạn qua mà chưa tới = trễ', () => {
  const buoc = [{ id: 'a', ten: 'Tiếp nhận', so_ngay_truoc_lap: 10 }, { id: 'b', ten: 'Gia công', so_ngay_truoc_lap: 6 },
    { id: 'c', ten: 'QC', so_ngay_truoc_lap: null }, { id: 'd', ten: 'Đóng gói', so_ngay_truoc_lap: 1 }];
  const r = lichCongDoan(buoc, 'b', '2027-03-20', '2027-03-15');
  assert.deepEqual(r.map((x) => [x.id, x.ngay, x.xong, x.dang, x.tre]), [
    ['a', '2027-03-10', true, false, false],
    ['b', '2027-03-14', false, true, true],
    ['d', '2027-03-19', false, false, false],
  ]);
});

test('lịch lùi từ ngày lắp: bỏ cột chưa cài số ngày, đánh dấu hạn đã qua', () => {
  const buoc = [{ ten: 'Tiếp nhận', so_ngay_truoc_lap: 10 }, { ten: 'Duyệt', so_ngay_truoc_lap: null }, { ten: 'Gia công', so_ngay_truoc_lap: 4 }, { ten: 'Đóng gói', so_ngay_truoc_lap: 0 }];
  assert.deepEqual(lichLui(buoc, '2027-03-05', '2027-02-24').map(({ id: _, ...x }) => x), [
    { ten: 'Tiếp nhận', so_ngay: 10, ngay: '2027-02-23', daQua: true },
    { ten: 'Gia công', so_ngay: 4, ngay: '2027-03-01', daQua: false },
    { ten: 'Đóng gói', so_ngay: 0, ngay: '2027-03-05', daQua: false },
  ]);
  assert.deepEqual(lichLui(buoc, '', '2027-02-24'), [], 'chưa có ngày lắp');
});
