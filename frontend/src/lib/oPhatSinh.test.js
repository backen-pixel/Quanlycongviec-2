import test from 'node:test';
import assert from 'node:assert/strict';
import { oMo, quaHan, sapO, vaiConThem } from './oPhatSinh.js';

const o = (id, trang_thai, han, vai = 'xuong') => ({ id, trang_thai, han, vai });

test('quaHan: chỉ ô còn mở và hạn trước hôm nay', () => {
  assert.equal(quaHan(o(1, 'dang_lam', '2026-12-01'), '2026-12-05'), true);
  assert.equal(quaHan(o(1, 'xong', '2026-12-01'), '2026-12-05'), false);
  assert.equal(quaHan(o(1, 'chua_xem', '2026-12-05'), '2026-12-05'), false);
  assert.equal(quaHan(o(1, 'chua_xem', null), '2026-12-05'), false);
});

test('sapO: quá hạn, rồi mở, rồi đóng', () => {
  const ds = [o(1, 'xong'), o(2, 'dang_lam', '2026-12-10'), o(3, 'chua_xem', '2026-12-01')];
  assert.deepEqual(sapO(ds, '2026-12-05').map((x) => x.id), [3, 2, 1]);
});

test('vaiConThem: bỏ vai đã có ô mở, vai đã đóng vẫn thêm lại được', () => {
  assert.equal(oMo(o(1, 'khong_can')), false);
  assert.deepEqual(vaiConThem([o(1, 'dang_lam', null, 'ke_toan'), o(2, 'xong', null, 'xuong')]), ['xuong', 'lich_lap', 'sale_bao_khach']);
});
