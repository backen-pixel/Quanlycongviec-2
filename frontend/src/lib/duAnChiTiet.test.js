// Chạy: node --test frontend/src/lib/duAnChiTiet.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { chang7ChiTiet, changLuoi, duBaoDuAn } from './duAnChiTiet.js';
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

test('tiền: nguồn chưa có số / bị ẩn không hiện 0; lãi gộp tạm tính nói rõ thiếu nguồn nào', async () => {
  const { dongChiPhi, laiGop } = await import('./duAnChiTiet.js');
  assert.deepEqual(dongChiPhi({ nguon: 'dat_xuong', so_tien: null, so_dong: 0, bi_an: false }), { so_tien: null, ghi_chu: 'Chưa có số' });
  assert.deepEqual(dongChiPhi({ nguon: 'mua_hang', so_tien: null, so_dong: 0, bi_an: true }), { so_tien: null, ghi_chu: 'Không có quyền xem ở công ty khác' });
  assert.deepEqual(dongChiPhi({ nguon: 'mua_hang', so_tien: 0, so_dong: 1, bi_an: false }), { so_tien: 0, ghi_chu: '1 dòng' });   // 0 thật (có dòng) thì vẫn là số
  assert.equal(dongChiPhi({ nguon: 'phat_sinh', so_tien: 500000, so_dong: 2, bi_an: true }).ghi_chu, '2 dòng · còn dòng ở công ty khác bạn không xem được');
  assert.deepEqual(laiGop({ lai_gop: null, thieu_nguon: ['hoa_don', 'dat_xuong'] }),
    { nhan: 'Lãi gộp', so_tien: null, ghi_chu: 'Chưa đủ số để tính — chưa có: hoá đơn, đặt xưởng' });
  assert.deepEqual(laiGop({ lai_gop: 1200000, thieu_nguon: ['phi_vc_ld', 'mua_hang'] }),
    { nhan: 'Lãi gộp tạm tính', so_tien: 1200000, ghi_chu: 'Chưa có: phí vận chuyển – lắp đặt, mua hàng' });
  // #29: thiếu giá đặt xưởng → không hiện số tạm tính
  assert.deepEqual(laiGop({ lai_gop: 105500000, thieu_nguon: ['dat_xuong', 'phi_vc_ld'] }),
    { nhan: 'Lãi gộp', so_tien: null, ghi_chu: 'Chưa có giá vốn / giá đặt xưởng — còn thiếu: phí vận chuyển – lắp đặt' });
  assert.deepEqual(laiGop({ lai_gop: 105500000, thieu_nguon: ['dat_xuong'] }), { nhan: 'Lãi gộp', so_tien: null, ghi_chu: 'Chưa có giá vốn / giá đặt xưởng' });
  assert.equal(laiGop({ lai_gop: 900000, thieu_nguon: [] }).nhan, 'Lãi gộp');
});

test('5.6 chặng của trang chi tiết: cùng luật 7 chặng với danh sách', () => {
  assert.equal(chang7ChiTiet(da([])), 'cho_ban_giao');
  assert.equal(chang7ChiTiet(da([], { don_cho: { cong_ty: 'Xưởng B', luc: '2026-12-19T09:00:00' } })), 'cho_xuong_nhan', '648: đơn đang chờ ở CRM xưởng');
  assert.equal(changLuoi(da([], { don_cho: { cong_ty: 'Xưởng B' } })), 'cho_ban_giao', 'đơn đang chờ: lưới đứng ở cột của deal');
  assert.equal(changLuoi(da([])), chang7ChiTiet(da([])), 'không có đơn chờ: lưới theo chặng như cũ');
  assert.equal(chang7ChiTiet(da([], { ket_thuc_luc: '2026-11-01', buoc_loai: 'thang' })), 'cho_ban_giao', 'deal thắng chưa bàn giao');
  assert.equal(chang7ChiTiet(da([], { ket_thuc_luc: '2026-11-01', buoc_loai: 'thuong' })), 'xong');
  assert.equal(chang7ChiTiet(da([the('san_xuat')])), 'cho_xuong_nhan');
  assert.equal(chang7ChiTiet(da([the('san_xuat', { tiep_nhan_luc: '2026-11-20' }), the('ldvc')])), 'san_xuat', 'thẻ lắp lập sẵn vẫn đang SX');
  assert.equal(chang7ChiTiet(da([the('san_xuat', { ket_thuc_luc: '2026-11-25' })])), 'cho_giao');
  assert.equal(chang7ChiTiet(da([the('san_xuat', { ket_thuc_luc: '2026-11-25' }), the('ldvc', { tiep_nhan_luc: '2026-11-26' })])), 'cho_giao', 'chưa có ngày giao');
  assert.equal(chang7ChiTiet(da([the('ldvc', { tiep_nhan_luc: '2026-11-26', ngay_giao: '2026-12-08' })])), 'giao_lap');
  assert.equal(chang7ChiTiet(da([the('ldvc', { ket_thuc_luc: '2026-12-09' })])), 'xong');
  // 618: lắp xong mà còn phải thu → Chờ thu tiền, như danh sách dự án
  assert.equal(chang7ChiTiet(da([the('ldvc', { ket_thuc_luc: '2026-12-09' })], { con_phai_thu: true })), 'cho_thu_tien');
});
