// Chạy: node --test frontend/src/lib/keHoachXuong.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { hanXuong, lichXuong, nhanLayHang } from './keHoachXuong.js';

test('nhãn ngày lấy hàng: Trễ khi đã qua (chưa xong), Sắp tới trong 3 ngày', () => {
  assert.deepEqual(nhanLayHang('2027-07-10', false, '2027-07-12'), ['do', 'Trễ']);
  assert.equal(nhanLayHang('2027-07-10', true, '2027-07-12'), null, 'thẻ lắp đặt đã xong');
  assert.deepEqual(nhanLayHang('2027-07-15', false, '2027-07-12'), ['vang', 'Sắp tới']);
  assert.equal(nhanLayHang('2027-07-16', false, '2027-07-12'), null);
  assert.equal(nhanLayHang(null, false, '2027-07-12'), null);
});

test('lịch xưởng: chưa xếp + trễ kế hoạch, xếp theo ngày, quá tải, sau hạn', () => {
  const the = [
    { id: 'a', so: 1, ngay_lap: '2027-07-20', ngay_xong_kh: '2027-07-13' },
    { id: 'b', so: 2, ngay_lap: '2027-07-14', ngay_giao: '2027-07-12', ngay_xong_kh: '2027-07-13' },   // ngày lắp lùi sau khi xếp → sau hạn lấy hàng
    { id: 'c', so: 3, ngay_lap: '2027-07-30', ngay_xong_kh: null },
    { id: 'd', so: 4, ngay_lap: '2027-07-18', ngay_xong_kh: '2027-07-01' },   // xếp trước khoảng, chưa xong
    { id: 'e', so: 5, ngay_lap: '2027-07-18', ngay_xong_kh: '2027-07-01', ket_thuc: true },
  ];
  const l = lichXuong(the, '2027-07-12', 7, 1);
  assert.deepEqual(l.chuaXep.map((b) => [b.id, b.treKh]), [['d', true], ['c', false]], 'trễ kế hoạch + chưa xếp, theo hạn xưởng');
  assert.equal(l.ngay.length, 7);
  assert.equal(l.cuoi, '2027-07-18');
  const n13 = l.ngay[1];
  assert.deepEqual([n13.ngay, n13.the.map((b) => b.id), n13.quaTai], ['2027-07-13', ['a', 'b'], true], 'ngày 13: 2 đơn > sức làm 1');
  assert.deepEqual(n13.the.map((b) => b.sauHan), [false, true], 'b sau ngày lấy hàng');
  assert.equal(lichXuong(the, '2027-07-12', 7, null).ngay[1].quaTai, false, 'không đặt sức làm thì không báo quá tải');
  assert.equal(hanXuong({ ngay_lap: '2027-07-20' }), '2027-07-20');
});
