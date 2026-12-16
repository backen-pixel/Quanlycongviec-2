// 488 (bai-hoc #13): đầu tệp khớp đuôi — tệp minh chứng đổi đuôi không qua.
const test = require('node:test');
const assert = require('node:assert');
const { dungDauTep, kiemDuoc } = require('../src/helpers/dauTep');

const b = (...x) => Uint8Array.from(x);
test('dungDauTep: khớp / sai / không kiểm được', () => {
  assert.strictEqual(dungDauTep('Bao gia.XLSX', b(0x50, 0x4b, 0x03, 0x04, 0x14)), true);
  assert.strictEqual(dungDauTep('bao-gia.xlsx', new TextEncoder().encode('Tủ bếp;50000000')), false);
  assert.strictEqual(dungDauTep('a.pdf', new TextEncoder().encode('%PDF-1.7')), true);
  assert.strictEqual(dungDauTep('a.jpg', b(0x89, 0x50, 0x4e, 0x47)), false, 'ảnh PNG đặt đuôi .jpg');
  assert.strictEqual(dungDauTep('a.webp', new TextEncoder().encode('RIFF\0\0\0\0WEBPVP8 ')), true);
  assert.strictEqual(dungDauTep('a.mp4', b(0, 0, 0, 0x20, 0x66, 0x74, 0x79, 0x70)), true);
  assert.strictEqual(dungDauTep('a.xls', b(0x50, 0x4b)), false, 'tệp ngắn hơn mẫu');
  assert.strictEqual(dungDauTep('a.csv', b(1, 2)), null);
  assert.strictEqual(dungDauTep('khong-duoi', b(1)), null);
  assert.strictEqual(kiemDuoc('x.DWG'), true);
  assert.strictEqual(kiemDuoc('x.dxf'), false);
});
