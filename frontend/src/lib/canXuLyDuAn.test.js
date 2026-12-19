// Chạy: node --test frontend/src/lib/canXuLyDuAn.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { canXuLy } from './canXuLyDuAn.js';

const hom = '2026-12-17';
const d = {
  deal: { id: 'dl' },
  the: [
    { id: 'sx1', module_ma: 'san_xuat', tiep_nhan_luc: null, ket_thuc_luc: null },
    { id: 'sx2', module_ma: 'san_xuat', tiep_nhan_luc: '2026-12-01', ket_thuc_luc: null },
    { id: 'sx3', module_ma: 'san_xuat', tiep_nhan_luc: null, ket_thuc_luc: '2026-12-02' },
    { id: 'sk', module_ma: 'su_kien', tiep_nhan_luc: null, ket_thuc_luc: null },
  ],
  viec: [
    { id: 'v1', xong: false, han: '2026-12-10' },
    { id: 'v2', xong: false, dang_chan: true, han: '2026-12-30' },
    { id: 'v3', xong: true, han: '2026-12-01' },
    { id: 'v4', xong: false, han: '2026-12-30' },
  ],
};

test('gom đủ loại: lệnh chưa nhận, việc quá hạn / chặn, vật tư trễ, còn thiếu, đợt quá hạn; đỏ trước', () => {
  const ds = canXuLy(d, { hom,
    truc: { chang_deal: null, vat_tu: [{ id: 'y1', trang_thai: 'cho_mua', can_ngay: '2026-12-10' }, { id: 'y2', trang_thai: 'da_ve', can_ngay: '2026-12-01' }] },
    dieuKien: { san_xuat: [{ ma: 'xuong_nhan', muc: 'chan', dat: false }, { ma: 'vat_tu', muc: 'nhac', dat: false }, { ma: 'x', muc: 'chan', dat: true }], coc: [{ ma: 'c', muc: 'chan', dat: false }] },
    tien: { da_thu: 10, dot: [{ ten: 'Cọc', so_tien: 10, han: '2026-12-01' }, { ten: 'Đợt 2', so_tien: 20, han: '2026-12-05' }, { ten: 'Đợt 3', so_tien: 5, han: '2027-01-01' }] } });
  assert.deepEqual(ds.map((x) => [x.loai, x.muc, x.the?.id || x.viec?.id || x.vat_tu?.id || x.dk?.ma || x.dot?.ten]), [
    ['chua_nhan', 'do', 'sx1'], ['viec', 'do', 'v1'], ['vat_tu', 'do', 'y1'], ['thieu', 'do', 'xuong_nhan'], ['dot', 'do', 'Đợt 2'],
    ['viec', 'vang', 'v2'], ['thieu', 'vang', 'vat_tu']]);
});

test('thiếu dữ liệu phụ (lỗi tải, không xem được tiền) thì chỉ còn phần của chi tiết dự án', () => {
  const ds = canXuLy(d, { hom, truc: null, dieuKien: null, tien: null });
  assert.deepEqual(ds.map((x) => x.loai), ['chua_nhan', 'viec', 'viec']);
  assert.deepEqual(canXuLy({ deal: {}, the: [], viec: [] }, { hom }), []);
});
