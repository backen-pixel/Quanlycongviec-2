// Chạy: node --test frontend/src/lib/dotCoc.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { gopDotCoc } from './dotCoc.js';

test('gopDotCoc: giữ đợt cũ, thêm cọc mới, bỏ trùng tên / tiền 0, ghi chú đã nhận', () => {
  const cu = [{ id: 'a', ten: 'Cọc đợt 1 (50%)', so_tien: '30000000', han: '2026-12-01', da_thu: 0 }];
  const coc = [
    { ten: 'CỌC ĐỢT 1 (50%)', so_tien: 30000000, da_nhan: true },   // trùng tên cũ (khác hoa thường + ghi chú) → bỏ
    { ten: 'Cọc đợt 2 (30%)', so_tien: 18000000.4, da_nhan: false },
    { ten: 'Còn lại', so_tien: 12000000, da_nhan: null },
    { ten: 'Rỗng', so_tien: 0 },
  ];
  const r = gopDotCoc(cu, coc);
  assert.deepEqual(r.ds, [
    { id: 'a', ten: 'Cọc đợt 1 (50%)', so_tien: 30000000, han: '2026-12-01' },
    { ten: 'Cọc đợt 2 (30%)', so_tien: 18000000, han: null },
    { ten: 'Còn lại', so_tien: 12000000, han: null },
  ]);
  assert.equal(r.them, 2); assert.equal(r.bo_qua, 2);
  assert.equal(gopDotCoc([], [{ ten: 'Cọc', so_tien: 5, da_nhan: true }]).ds[0].ten, 'Cọc (đã nhận theo file)');
  assert.equal(gopDotCoc(Array.from({ length: 20 }, (_, i) => ({ id: `${i}`, ten: `Đ${i}`, so_tien: 1 })), [{ ten: 'Mới', so_tien: 1 }]).them, 0, 'đủ 20 đợt thì thôi');
});
