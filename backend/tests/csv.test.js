const test = require('node:test');
const assert = require('node:assert');
const { taoCsv, docCsv } = require('../src/helpers/csv');

test('taoCsv: BOM, bọc ô có dấu phẩy / ngoặc kép, chặn công thức', () => {
  const s = taoCsv([['a', 'Tên'], ['b', 'Ghi chú']], [{ a: 'Nguyễn, Văn A', b: '=HYPERLINK("x")' }, { a: 'Lê "B"', b: null }]);
  assert.ok(s.startsWith('﻿Tên,Ghi chú\r\n'));
  assert.ok(s.includes('"Nguyễn, Văn A"'));
  assert.ok(s.includes(`"'=HYPERLINK(""x"")"`), 'ô bắt đầu bằng = phải có dấu nháy đơn');
  assert.ok(s.includes('"Lê ""B"""'));
});

test('docCsv đọc lại được thứ taoCsv viết ra, bỏ dòng trống, nhận cả dấu chấm phẩy', () => {
  const s = taoCsv([['a', 'A'], ['b', 'B']], [{ a: 'x, y', b: 'dòng\nhai' }]);
  assert.deepStrictEqual(docCsv(s), [['A', 'B'], ['x, y', 'dòng\nhai']]);
  assert.deepStrictEqual(docCsv('a;b\r\n\r\n1;2'), [['a', 'b'], ['1', '2']]);
});

test('xuất CSV: ngày ISO thành dd/mm/yyyy', () => {
  const { taoCsv } = require('../src/helpers/csv');
  const csv = taoCsv([['ngay_vao', 'Ngày vào'], ['ma', 'Mã']], [{ ngay_vao: '2026-03-05', ma: '2026-03-05x' }]);
  assert.ok(csv.includes('05/03/2026,2026-03-05x'));
});
