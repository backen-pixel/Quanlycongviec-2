// Chạy: node --test frontend/src/lib/tongQuanXuong.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { tomTatXuong } from './tongQuanXuong.js';

test('tổng quan xưởng: chờ tiếp nhận, trễ, sắp hạn, đúng hạn, xong tháng, theo phân loại', () => {
  const loai = { a: 'bat_dau', b: 'thuong', x: 'thang', h: 'huy' };
  const ds = [
    { id: 1, buoc_id: 'a', tu_crm: true, han_chot: '2026-11-20', truong: { pl: 'Tủ bếp' } },             // chờ nhận + trễ
    { id: 2, buoc_id: 'b', tu_crm: true, tiep_nhan_luc: 't', han_chot: '2026-11-30', truong: { pl: 'Cửa' }, cho_vat_tu: 2 },  // sắp hạn (≤ 2 ngày), chờ vật tư
    { id: 3, buoc_id: 'b', han_chot: '2026-12-10', truong: { pl: 'Tủ bếp' } },                              // đúng hạn
    { id: 4, buoc_id: 'b', truong: {} },                                                                    // không hạn → đúng hạn
    { id: 5, buoc_id: 'b', han_chot: '2026-11-10' },                                                       // trễ, trễ hơn #1
    { id: 6, buoc_id: 'x', ket_thuc_luc: 't' }, { id: 7, buoc_id: 'h', ket_thuc_luc: 't' },                 // xong / huỷ
  ];
  const k = tomTatXuong(ds, loai, 'pl', '2026-11-28');
  assert.deepEqual([k.mo, k.cho_nhan, k.tre, k.sap_han, k.dung_han, k.xong_thang], [5, 1, 2, 1, 2, 1]);
  assert.equal(k.cho_vat_tu, 1, 'thẻ còn vật tư chưa về');
  assert.deepEqual(k.phan_loai, { 'Tủ bếp': 2, 'Cửa': 1, 'Chưa phân loại': 2 });
  assert.deepEqual(k.ds_tre.map((b) => b.id), [5, 1], 'trễ lâu nhất lên đầu');
  assert.deepEqual(tomTatXuong(null, loai, null, '2026-11-28').phan_loai, {}, 'không chia phân loại khi không có trường');
});
