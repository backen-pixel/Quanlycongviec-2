// Chạy: node --test frontend/src/lib/lichLap.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { congNgay, dauTuan, lichTuan, tinDoiLich } from './lichLap.js';

test('lịch lắp tuần: thứ Hai đầu tuần, xếp giao / lắp theo ngày, lọc phụ trách', () => {
  assert.equal(dauTuan('2027-03-18'), '2027-03-15', 'thứ Năm → thứ Hai');
  assert.equal(dauTuan('2027-03-21'), '2027-03-15', 'Chủ nhật vẫn thuộc tuần bắt đầu thứ Hai trước đó');
  assert.equal(dauTuan('2027-03-15'), '2027-03-15');
  assert.equal(congNgay('2027-02-27', 2), '2027-03-01', 'qua tháng');
  const ds = [
    { so: 3, ngay_giao: '2027-03-16', ngay_lap: '2027-03-18', phu_trach: 'An' },
    { so: 1, ngay_giao: '2027-03-18', ngay_lap: '2027-03-25', phu_trach: 'Bình' },   // lắp tuần sau → chỉ hiện ngày giao
    { so: 2, ngay_lap: '2027-03-18', phu_trach: 'An' },
  ];
  const t = lichTuan(ds, '2027-03-15');
  assert.equal(t.length, 7);
  assert.deepEqual(t[1].viec.map((v) => [v.loai, v.b.so]), [['giao', 3]]);
  assert.deepEqual(t[3].viec.map((v) => [v.loai, v.b.so]), [['giao', 1], ['lap', 2], ['lap', 3]], 'giao trước, rồi theo số');
  assert.equal(t.flatMap((d) => d.viec).length, 4);
  assert.deepEqual(lichTuan(ds, '2027-03-15', 'An').flatMap((d) => d.viec).map((v) => v.b.so), [3, 2, 3]);
  assert.equal(lichTuan(null, '2027-03-15').flatMap((d) => d.viec).length, 0);
});

test('298: lắp nhiều ngày hiện ở từng ngày; lọc khớp cả người tham gia', () => {
  const ds = [{ so: 7, ngay_lap: '2027-03-14', so_ngay_lap: 3, phu_trach: 'Điều phối', nguoi_tham_gia: ['Thợ A'] }];   // bắt đầu Chủ nhật tuần trước
  const t = lichTuan(ds, '2027-03-15');
  assert.deepEqual(t.flatMap((d) => d.viec.map((v) => [d.ngay, v.thu, v.tong])), [['2027-03-15', 2, 3], ['2027-03-16', 3, 3]]);
  assert.equal(lichTuan(ds, '2027-03-15', 'Thợ A').flatMap((d) => d.viec).length, 2, 'người tham gia');
  assert.equal(lichTuan(ds, '2027-03-15', 'Thợ B').flatMap((d) => d.viec).length, 0);
});

test('tinDoiLich (#17): ngày dd/mm/yyyy, có / không tên khách, không lý do nội bộ', () => {
  const a = tinDoiLich({ khach: 'Lan', cu: '2026-12-11', moi: '2026-12-13' });
  assert.match(a, /^Chào anh\/chị Lan, bên em xin báo lịch lắp đặt dời từ ngày 11\/12\/2026 sang ngày 13\/12\/2026\./);
  assert.match(tinDoiLich({ cu: null, moi: '2027-01-02' }), /^Chào anh\/chị, .*từ ngày chưa hẹn sang ngày 02\/01\/2027/);
});
