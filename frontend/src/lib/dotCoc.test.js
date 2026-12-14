// Chạy: node --test frontend/src/lib/dotCoc.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { canhBaoBanKhac, gopDotCoc } from './dotCoc.js';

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

test('dotQuaHan (566): trừ dần đã thu theo thứ tự đợt, kể cả đợt không hạn; chưa tới hạn / không hạn không đỏ', async () => {
  const { dotQuaHan } = await import('./dotCoc.js');
  const dot = [{ ten: 'Cọc 1', so_tien: 2e6, han: '2026-12-01' }, { ten: 'Cọc 2', so_tien: 3e6, han: '2026-12-02' },
    { ten: 'Giao', so_tien: 4e6, han: '2026-12-20' }, { ten: 'Còn lại', so_tien: 6e6, han: null }];
  assert.deepEqual([...dotQuaHan(dot, 0, '2026-12-03')].sort(), [0, 1]);
  assert.deepEqual([...dotQuaHan(dot, 2e6, '2026-12-03')], [1], 'thu 2 tr đủ Cọc 1 (đợt đầu)');
  assert.equal(dotQuaHan(dot, 5e6, '2026-12-03').size, 0);
  assert.equal(dotQuaHan(dot, 0, '2026-12-01').size, 0, 'đúng ngày hạn chưa tính quá hạn');
  // như #413: ba đợt không hạn đã thu 110 tr, đợt 6 tr quá hạn chưa thu → đỏ (trước 566: tiền ba đợt kia che mất)
  const d413 = [{ so_tien: 45e6, han: null }, { so_tien: 35e6, han: null }, { so_tien: 30e6, han: null }, { so_tien: 6e6, han: '2026-12-09' }];
  assert.deepEqual([...dotQuaHan(d413, 110e6, '2026-12-10')], [3]);
  assert.equal(dotQuaHan(d413, 116e6, '2026-12-10').size, 0);
});

test('lechTongDot: cảnh báo khi tổng đợt khác tổng hoá đơn', async () => {
  const { lechTongDot } = await import('./dotCoc.js');
  assert.equal(lechTongDot([{ so_tien: '5000000' }, { so_tien: 6e6 }], 11e6), null);
  assert.equal(lechTongDot([{ so_tien: 5e6 }, { so_tien: 6e6 }], '9000000'), 11e6);
  assert.equal(lechTongDot([{ so_tien: 5e6 }], null), null, 'chưa có hoá đơn');
  assert.equal(lechTongDot([], 9e6), null, 'chưa chia đợt');
});

test('canhBaoBanKhac (489): nhắc khi thẻ đã có báo giá khác được chấp nhận', () => {
  const v1 = { id: 1, loai: 'bao_gia', ma: 'BG-00001 v1', trang_thai: 'chap_nhan', co_tiep: true };
  const v3 = { id: 3, loai: 'bao_gia', ma: 'BG-00001 v3', trang_thai: 'da_gui' };
  const dh = { id: 9, loai: 'don_hang', ma: 'DH-00001', trang_thai: 'moi' };
  assert.match(canhBaoBanKhac([v1, v3, dh], v3), /^Thẻ đã có BG-00001 v1 được chấp nhận và đã lập đơn\. Lập thêm đơn từ BG-00001 v3/);
  assert.equal(canhBaoBanKhac([v1, v3], v1), '', 'chính nó không tính');
  assert.equal(canhBaoBanKhac([v3, dh], v3), '', 'chưa có bản chấp nhận');
  assert.equal(canhBaoBanKhac([v1, dh], dh), '', 'đơn → hoá đơn không nhắc');
});
