// Chạy: node --test frontend/src/lib/lenhTask.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { datHanVaoLenh, docLenhTask, khopNguoi } from './lenhTask.js';

const HOM_NAY = new Date(2026, 10, 27);   // 27/11/2026
const LOAI = [{ id: 'k', ten: 'Kính có phí' }, { id: 's', ten: 'Sửa lỗi lắp' }];
const NGUOI = [{ id: '1', ho_ten: 'Nguyễn Văn Nhựt' }, { id: '2', ho_ten: 'Trương An' }, { id: '3', ho_ten: 'Trương Bình' }];

test('dạng có loại: loại, tiêu đề, hạn có giờ, @tên sau hạn', () => {
  const x = docLenhTask('/task kính có phí: thiếu 2 tấm | hạn 12/12 15:30 @Nhựt', LOAI, HOM_NAY);
  assert.equal(x.kieu, 'loai'); assert.equal(x.loai.id, 'k'); assert.equal(x.tieuDe, 'thiếu 2 tấm');
  assert.deepEqual(x.han, { ngay: '2026-12-12', gio: '15:30', chu: '12/12 15:30' });
  assert.deepEqual(x.nguoi, ['Nhựt']);
});

test('loại gõ tắt ≥ 3 chữ; loại sai → loai null; không ghi hạn → han null', () => {
  assert.equal(docLenhTask('/task sửa: x', LOAI, HOM_NAY).loai.id, 's');
  assert.equal(docLenhTask('/task abc: x', LOAI, HOM_NAY).loai, null);
  assert.equal(docLenhTask('/task kính có phí: x', LOAI, HOM_NAY).han, null);
});

test('ngày đã qua → năm sau; mai; ngày sai → không có hạn', () => {
  assert.equal(docLenhTask('/task kính có phí: x | hạn 05/01', LOAI, HOM_NAY).han.ngay, '2027-01-05');
  assert.equal(docLenhTask('/task kính có phí: x | hạn mai', LOAI, HOM_NAY).han.ngay, '2026-11-28');
  assert.equal(docLenhTask('/task kính có phí: x | hạn 31/02', LOAI, HOM_NAY).han, null);
});

test('dạng tự do: nội dung | thời gian | người', () => {
  const x = docLenhTask('/task : đo lại cửa | 30/11 9:00 | Nhựt, @Trương An', LOAI, HOM_NAY);
  assert.equal(x.kieu, 'tu_do'); assert.equal(x.tieuDe, 'đo lại cửa');
  assert.deepEqual(x.han, { ngay: '2026-11-30', gio: '09:00', chu: '30/11 09:00' });
  assert.deepEqual(x.nguoi, ['Nhựt', 'Trương An']);
  assert.equal(docLenhTask('/task : x | thứ hai | A', LOAI, HOM_NAY).saiThoiGian, true);
});

test('không phải lệnh', () => {
  assert.equal(docLenhTask('task x', LOAI, HOM_NAY), null);
  assert.equal(docLenhTask('/tasks x', LOAI, HOM_NAY), null);
});

test('khớp người: đúng, một phần, trùng, thiếu', () => {
  const r = khopNguoi(['nhựt', 'Trương', 'Lan', 'Trương An'], NGUOI);
  assert.deepEqual(r.khop.map((n) => n.id), ['1', '2']);
  assert.deepEqual(r.trung, ['Trương']); assert.deepEqual(r.thieu, ['Lan']);
});

test('đặt hạn vào lệnh: dạng loại (giữ @tên), dạng tự do (ô giữa), bỏ hạn', () => {
  assert.equal(datHanVaoLenh('/task Kính có phí: x | hạn 01/12 @Nhựt', '2026-12-12', '15:30'), '/task Kính có phí: x | hạn 12/12 15:30 @Nhựt');
  assert.equal(datHanVaoLenh('/task Kính có phí: x', '2026-12-12'), '/task Kính có phí: x | hạn 12/12');
  assert.equal(datHanVaoLenh('/task : x | | Nhựt', '2026-12-12'), '/task : x | 12/12 | Nhựt');
  assert.equal(datHanVaoLenh('/task Kính có phí: x | hạn 12/12', ''), '/task Kính có phí: x');
});
