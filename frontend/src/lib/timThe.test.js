// Chạy: node --test frontend/src/lib/timThe.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { khopTim, tachTim } from './timThe.js';

const b = { so: 183, tieu_de: 'Thu Trần — tủ bếp', khach_ten: 'Trần Thị Thu', khach_sdt: '84902661762', phu_trach: 'Nguyễn Quản Trị',
  dia_chi: '12 Lê Lợi, Q1', nguon: 'Facebook', trang: ['Tủ Bếp Phúc Đạt'], nhan: [{ ten: 'Khách VIP' }] };
const co = (q, x = b, buoc = 'Mới') => khopTim(x, tachTim(q), buoc);

test('tìm thẻ: tên không dấu, SĐT nhiều kiểu, mã thẻ, nhiều từ, trường phụ', () => {
  assert.ok(co(''), 'trống thì không lọc');
  assert.ok(co('thu tran') && co('THU TRẦN') && co('tran thi'), 'tên khách / tiêu đề không dấu, hoa thường');
  assert.ok(co('0902661762') && co('0902 661 762') && co('+84 902.661.762') && co('661762'), 'SĐT khách (84 → 0), có dấu cách / chấm, một phần');
  assert.ok(co('#183') && co('183'), 'mã thẻ');
  assert.ok(!co('#661', b) && co('661762'), '#số chỉ khớp đúng mã, không khớp một phần SĐT');
  assert.ok(!co('18'), 'số ngắn không khớp bừa vào SĐT');
  assert.ok(co('thu 0902'), 'nhiều từ: tên + đầu SĐT');
  assert.ok(!co('thu 0903'), 'mọi từ phải khớp');
  assert.ok(co('quan tri') && co('le loi') && co('facebook') && co('phuc dat') && co('vip') && co('moi'), 'phụ trách, địa chỉ, nguồn, trang, nhãn, giai đoạn');
  assert.ok(!co('lan'), 'không có thì không khớp');
  assert.ok(co('0903948706', { so: 1, tieu_de: 'Anh Long — 0903948706' }), 'SĐT nằm trong tiêu đề lead');
});
