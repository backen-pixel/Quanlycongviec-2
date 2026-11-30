// Chạy: node --test frontend/src/lib/keHoachSx.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { demNgayLamViec, lichCongDoan, lichLui, ngayTiepNhan, quyDinh7Ngay } from './keHoachSx.js';

test('280 quy định 7 ngày: sớm nhất = tiếp nhận + 6, hoàn thành = lắp − 2, qua tháng', () => {
  const q = quyDinh7Ngay('2027-03-03', '2027-02-25');
  assert.equal(q.somNhat, '2027-03-03');
  assert.equal(q.du, true);
  assert.equal(q.hoanThanh, '2027-03-01');
  assert.deepEqual(q.buoc.map((b) => [b.ten, b.tu, b.den]), [
    ['Kế hoạch', '2027-02-25', '2027-02-25'], ['Gia công', '2027-02-26', '2027-02-27'],
    ['Hoàn thiện', '2027-02-28', '2027-03-01'], ['Giao hàng', '2027-03-02', '2027-03-02'], ['Lắp đặt', '2027-03-03', '2027-03-03']]);
  assert.equal(quyDinh7Ngay('2027-03-02', '2027-02-25').du, false, 'thiếu 1 ngày');
  assert.equal(quyDinh7Ngay('', '2027-02-25').du, null, 'chưa có ngày lắp');
});

test('279 ngày làm việc + ngày tiếp nhận dự kiến (bỏ Chủ nhật, ngày lễ)', () => {
  // 2027-03-07 là Chủ nhật; 2027-03-10 là ngày lễ thử
  const lv = (d) => (new Date(`${d}T00:00`).getDay() === 0 || d === '2027-03-10' ? 0 : 1);
  assert.equal(demNgayLamViec('2027-03-05', '2027-03-12', lv), 5, 'T6 → T6 tuần sau: bỏ CN + lễ');
  assert.equal(demNgayLamViec('2027-03-12', '2027-03-05', lv), -5);
  assert.equal(demNgayLamViec('2027-03-05', '2027-03-05', lv), 0);
  assert.equal(ngayTiepNhan('2027-03-05', 9, lv), '2027-03-05', 'trước 12h: hôm đó');
  assert.equal(ngayTiepNhan('2027-03-06', 15, lv), '2027-03-08', 'thứ Bảy chiều → qua Chủ nhật → thứ Hai');
  assert.equal(ngayTiepNhan('2027-03-09', 13, lv), '2027-03-11', 'hôm sau là lễ → ngày kế');
});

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
