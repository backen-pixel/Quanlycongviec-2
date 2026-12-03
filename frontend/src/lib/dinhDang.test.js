// Chạy: node --test frontend/src/lib/dinhDang.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { tienTrongCauVN } from './dinhDang.js';

test('tienTrongCauVN: số tiền kiểu Anh trước "đ" → dấu chấm; phần khác giữ nguyên', () => {
  assert.equal(tienTrongCauVN('Giảm vượt số còn phải thu của thẻ (còn 2,000,000 đ)'), 'Giảm vượt số còn phải thu của thẻ (còn 2.000.000 đ)');
  assert.equal(tienTrongCauVN('Tổng mới (1,234,567,890 đ) nhỏ hơn số đã thu (5,000đ)'), 'Tổng mới (1.234.567.890 đ) nhỏ hơn số đã thu (5.000đ)');
  assert.equal(tienTrongCauVN('Còn 900 đ'), 'Còn 900 đ');
  assert.equal(tienTrongCauVN('Danh sách 1,2,3 việc'), 'Danh sách 1,2,3 việc');   // không phải tiền → giữ
  assert.equal(tienTrongCauVN('Đã có 2.000.000 đ'), 'Đã có 2.000.000 đ');
  assert.equal(tienTrongCauVN(undefined), undefined);
});
