// Chạy: node --test frontend/src/lib/dieuPhoiLap.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { bangDieuPhoi, idDoi, keoTha, trungLich } from './dieuPhoiLap.js';

const ds = [
  { id: 'a', so: 1, phu_trach: 'Đội Bình', ngay_giao: '2027-03-15', gio_giao: '08:00', ngay_lap: '2027-03-16' },
  { id: 'b', so: 2, phu_trach: 'Đội Bình', ngay_giao: '2027-03-15', gio_giao: '08:00', ngay_lap: '2027-03-16', so_ngay_lap: 2 },
  { id: 'c', so: 3, phu_trach: 'Đội An', ngay_lap: '2027-03-16' },
  { id: 'd', so: 4, ngay_giao: '2027-03-17', ngay_lap: '2027-03-18' },
  { id: 'e', so: 5, phu_trach: 'Đội An', ngay_lap: '2027-03-16', ket_thuc: true },
];

test('5.9 bảng điều phối: hàng theo đội (chưa giao ở cuối), ô theo ngày, trùng lịch', () => {
  const t = bangDieuPhoi(ds, '2027-03-15');
  assert.deepEqual(t.doi, ['Đội An', 'Đội Bình', '']);
  assert.equal(t.ngay.length, 7);
  assert.deepEqual(t.o['Đội Bình|2027-03-15'].map((v) => [v.loai, v.b.so]), [['giao', 1], ['giao', 2]]);
  assert.deepEqual(t.o['Đội Bình|2027-03-17'].map((v) => [v.loai, v.b.so, v.thu]), [['lap', 2, 2]], 'lắp 2 ngày: ngày 2/2');
  assert.deepEqual(t.o['|2027-03-17'].map((v) => v.loai), ['giao']);
  assert.deepEqual(t.trung, {
    'Đội Bình|2027-03-15': '2 thẻ lấy hàng cùng giờ 08:00',
    'Đội Bình|2027-03-16': '2 thẻ lắp cùng ngày',
  }, 'Đội An 16/03: thẻ 5 đã kết thúc không tính trùng');
  assert.equal(trungLich([{ loai: 'lap', b: {} }, { loai: 'giao', b: {} }]), null, 'một lắp + một giao không trùng');
  assert.deepEqual(bangDieuPhoi(null, '2027-03-15').doi, ['']);
});

test('5.9 kéo thả: chỉ đổi ngày lấy hàng và đội; ngày lắp không đổi ở đây', () => {
  const giao = { loai: 'giao', b: ds[0] };
  const lap = { loai: 'lap', b: ds[0] };
  assert.equal(keoTha(giao, '2027-03-15', 'Đội Bình', '2027-03-15'), null, 'thả lại chỗ cũ');
  assert.deepEqual(keoTha(giao, '2027-03-15', 'Đội Bình', '2027-03-14'), { ngay_giao: '2027-03-14' });
  assert.deepEqual(keoTha(giao, '2027-03-15', 'Đội An', '2027-03-17'), { ngay_giao: '2027-03-17', doi: 'Đội An', canh_bao: 'Ngày lấy hàng sau ngày lắp' });
  assert.deepEqual(keoTha(lap, '2027-03-16', 'Đội An', '2027-03-16'), { doi: 'Đội An' }, 'lượt lắp kéo dọc = đổi đội');
  assert.deepEqual(keoTha(lap, '2027-03-16', 'Đội Bình', '2027-03-18'), { de_nghi_lap: '2027-03-18' }, '496: lượt lắp kéo ngang = xin dời ngày lắp');
  assert.deepEqual(keoTha({ loai: 'lap', b: ds[1], thu: 2, tong: 2 }, '2027-03-17', 'Đội Bình', '2027-03-19'), { de_nghi_lap: '2027-03-18' },
    'lắp 2 ngày: kéo ngày thứ 2 thì ngày bắt đầu dời cùng số ngày');
  assert.ok(keoTha(lap, '2027-03-16', 'Đội An', '2027-03-17').loi, 'kéo chéo (đổi cả ngày lẫn đội) = lỗi');
  assert.ok(keoTha({ loai: 'giao', b: ds[4] }, '2027-03-16', 'Đội An', '2027-03-17').loi, 'thẻ đã kết thúc');
  assert.deepEqual(keoTha({ loai: 'giao', b: ds[3] }, '2027-03-17', '', '2027-03-17'), null, 'chưa giao → chưa giao');
});

test('496 trùng lịch lắp xét buổi: sáng + chiều không trùng; hai sáng, hoặc có lượt cả ngày thì trùng', () => {
  const l = (gio, x = {}) => ({ loai: 'lap', b: { gio_lap: gio }, ...x });
  assert.equal(trungLich([l('08:00'), l('14:00')]), null);
  assert.equal(trungLich([l('08:00'), l('10:30:00')]), '2 thẻ lắp cùng buổi sáng');
  assert.equal(trungLich([l('13:00'), l('15:00')]), '2 thẻ lắp cùng buổi chiều');
  assert.equal(trungLich([l('08:00'), l(null)]), '2 thẻ lắp cùng ngày', 'chưa giờ = cả ngày');
  assert.equal(trungLich([l('14:00'), l('08:00', { thu: 2, tong: 3 })]), '2 thẻ lắp cùng ngày', 'ngày thứ 2 của lắp nhiều ngày = cả ngày');
});

test('5.9 tên đội → id: một người thì được, trùng tên hoặc đã rời thì báo', () => {
  const nguoi = [{ id: '1', ho_ten: 'Đội An' }, { id: '2', ho_ten: 'Đội Bình' }, { id: '3', ho_ten: 'Đội Bình' }];
  assert.deepEqual(idDoi(nguoi, 'Đội An'), { id: '1' });
  assert.deepEqual(idDoi(nguoi, ''), { id: null });
  assert.match(idDoi(nguoi, 'Đội Bình').loi, /2 người/);
  assert.match(idDoi(nguoi, 'Đội Cũ').loi, /không còn/);
});
