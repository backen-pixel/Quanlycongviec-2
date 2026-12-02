import test from 'node:test';
import assert from 'node:assert';
import { congNgay, goiYGiaHan, lyDoGiaHan } from './giaHanPhatSinh.js';

test('cộng ngày qua tháng, năm', () => {
  assert.strictEqual(congNgay('2026-12-28', 5), '2027-01-02');
  assert.strictEqual(congNgay('2028-02-27', 2), '2028-02-29');
});

test('gợi ý: chỉ thẻ mở được, chưa kết thúc, có hạn', () => {
  const ht = {
    goc: { id: 'd', so: 1, tieu_de: 'Deal', module: 'CRM', han_chot: '2026-12-20', mo_duoc: true },
    the: [
      { id: 'sx', so: 2, tieu_de: 'SX', module: 'Sản xuất', han_chot: '2026-12-10', mo_duoc: true },
      { id: 'an', han_chot: '2026-12-10', mo_duoc: false },
      { id: 'xong', han_chot: '2026-12-10', mo_duoc: true, ket_thuc_luc: '2026-12-01T00:00:00Z' },
      { id: 'khong_han', mo_duoc: true },
    ],
  };
  assert.deepStrictEqual(goiYGiaHan(ht, 3).map((x) => [x.id, x.cu, x.moi]), [['d', '2026-12-20', '2026-12-23'], ['sx', '2026-12-10', '2026-12-13']]);
  assert.deepStrictEqual(goiYGiaHan(null, 3), []);
});

test('lý do gia hạn', () => {
  assert.strictEqual(lyDoGiaHan({ loai: 'Đổi thiết kế', ghi_chu: 'Đổi màu', so_ngay_han: 5 }), 'Phát sinh: Đổi thiết kế — Đổi màu (+5 ngày)');
  assert.strictEqual(lyDoGiaHan({ loai: 'A', ghi_chu: 'x'.repeat(600), so_ngay_han: 1 }).length, 500);
});
