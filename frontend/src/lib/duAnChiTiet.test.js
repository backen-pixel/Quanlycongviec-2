// Chạy: node --test frontend/src/lib/duAnChiTiet.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { duBaoDuAn } from './duAnChiTiet.js';
import { nhanDuBao } from './duAn.js';

const NAY = '2026-11-30';
const the = (module_ma, them = {}) => ({ module_ma, ket_thuc_luc: null, ngay_lap: '2026-12-09', ...them });
const da = (cac, deal = {}) => ({ deal: { ngay_lap: '2026-12-09', ket_thuc_luc: null, ...deal }, the: cac });

test('đang sản xuất: hạn = lắp − 2, KHÔNG theo hạn cột đã quá của thẻ xưởng', () => {
  // thẻ thử #109: thẻ SX thừa hưởng han_chot 28/11 của deal (qua_han) nhưng dự án còn 7 ngày tới ngày hoàn thiện
  const k = duBaoDuAn(da([the('san_xuat', { han_chot: '2026-11-28', qua_han: true })]), NAY);
  assert.deepEqual(k, { chang: 'san_xuat', han_dang_chay: '2026-12-07', du_bao: 'dung', so_ngay: 7 });
  assert.deepEqual(nhanDuBao(k), ['Đúng tiến độ', 'xanh']);
});

test('đang sản xuất: ngày hoàn thiện xưởng tự xếp thắng lắp − 2; nhiều thẻ lấy ngày sớm nhất; thẻ thiếu ngày lắp lấy của deal', () => {
  assert.equal(duBaoDuAn(da([the('san_xuat', { ngay_xong_kh: '2026-12-02' })]), NAY).han_dang_chay, '2026-12-02');
  assert.equal(duBaoDuAn(da([the('san_xuat'), the('san_xuat', { ngay_lap: '2026-12-05' })]), NAY).han_dang_chay, '2026-12-03');
  assert.equal(duBaoDuAn(da([the('san_xuat', { ngay_lap: null })]), NAY).han_dang_chay, '2026-12-07');
});

test('ngưỡng: trễ khi đã qua hạn, nguy cơ khi còn ≤ 3 ngày (kể cả hạn hôm nay), còn lại đúng tiến độ', () => {
  const voi = (ngay_xong_kh) => duBaoDuAn(da([the('san_xuat', { ngay_xong_kh })]), NAY);
  assert.deepEqual([voi('2026-11-28'), voi(NAY), voi('2026-12-03'), voi('2026-12-04')].map((k) => [k.du_bao, k.so_ngay]),
    [['tre', 2], ['nguy_co', 0], ['nguy_co', 3], ['dung', 4]]);
  assert.deepEqual(nhanDuBao(voi('2026-11-28')), ['Trễ 2 ngày', 'do']);
});

test('đang giao, lắp: hạn = ngày lắp; thẻ Lắp đặt lập sẵn còn mở thì dự án ở chặng Giao, lắp dù xưởng chưa xong (như ds_du_an)', () => {
  assert.deepEqual(duBaoDuAn(da([the('san_xuat'), the('ldvc')]), NAY), { chang: 'ldvc', han_dang_chay: '2026-12-09', du_bao: 'dung', so_ngay: 9 });
  // xưởng xong, chưa có thẻ Lắp đặt: vẫn là Giao, lắp theo ngày lắp của deal
  assert.deepEqual(duBaoDuAn(da([the('san_xuat', { ket_thuc_luc: '2026-11-29T00:00:00Z' })]), NAY).chang, 'ldvc');
});

test('chưa có hạn là nhóm riêng; chưa bàn giao là chặng Chốt; lắp xong là Xong', () => {
  assert.deepEqual(duBaoDuAn(da([the('san_xuat', { ngay_lap: null })], { ngay_lap: null }), NAY), { chang: 'san_xuat', han_dang_chay: null, du_bao: 'chua_han', so_ngay: null });
  assert.deepEqual(duBaoDuAn(da([]), NAY), { chang: 'crm', han_dang_chay: null, du_bao: 'chua_han', so_ngay: null });
  const xong = duBaoDuAn(da([the('san_xuat', { ket_thuc_luc: 'x' }), the('ldvc', { ket_thuc_luc: 'x' })]), NAY);
  assert.deepEqual(xong, { chang: 'xong', han_dang_chay: null, du_bao: null, so_ngay: null });
  assert.deepEqual(nhanDuBao(xong), ['Đã xong', 'xanh']);
});
