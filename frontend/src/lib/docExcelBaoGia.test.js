// Chạy: node --test frontend/src/lib/docExcelBaoGia.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { createRequire } from 'node:module';
import { docBaoGiaExcel, dsSheetBaoGia } from './docExcelBaoGia.js';

const XLSX = createRequire(import.meta.url)('xlsx');   // gói của frontend/node_modules
const FILE_THAT = 'C:\\Projects\\Quanlycongviec\\backend\\_tmp_bg.xlsx';   // chỉ đọc, không chép vào repo

const _ = '';
const PT = { pt: true };   // đánh dấu ô định dạng %
/** Dựng workbook như file thật: ô % mang định dạng '0%', ghi ra rồi đọc lại để có chữ hiển thị. */
function soTay(aoa, merges, ten = 'Báo giá') {
  const ws = XLSX.utils.aoa_to_sheet(aoa.map((r) => r.map((c) => (c && c.pt !== undefined ? c.v : c))));
  aoa.forEach((r, i) => r.forEach((c, j) => { if (c && c.pt) ws[XLSX.utils.encode_cell({ r: i, c: j })].z = '0%'; }));
  ws['!merges'] = merges.map((m) => XLSX.utils.decode_range(m));
  const wb = XLSX.utils.book_new();
  XLSX.utils.book_append_sheet(wb, ws, ten);
  return XLSX.read(XLSX.write(wb, { type: 'buffer', bookType: 'xlsx' }), { type: 'buffer', cellFormula: false });
}
const p = (v) => ({ ...PT, v });

// Mẫu Bếp Vạn Phú Thành: phần I tiêu đề 2 dòng (Quy cách → Cao/Ngang/Sâu), không có cột SL (SL ở "Dài (m)");
// phần II, III có tiêu đề riêng; III có MÃ HÀNG + %CK 0,35 + số tiền CK.
const MAU = [
  ['CÔNG TY TNHH BẾP VẠN PHÚ THÀNH — MST: 0316409790'],
  ['BẢNG BÁO GIÁ TỦ BẾP NHÔM'],
  [],
  [_, 'Khách hàng: Anh Minh', _, _, _, _, _, _, _, _, _, _, 'Phụ trách KD: Lan'],
  [_, 'SĐT liên lạc: 0909123456', _, _, _, _, _, _, _, _, _, _, 'SĐT: 0912000111'],
  [_, 'Địa chỉ: 12 Lê Lợi, Q1'],
  ['STT', 'HẠNG MỤC THI CÔNG', _, 'ĐVT', 'Dài \r\n(m)', 'Quy Cách', _, _, 'Đơn Giá', '% Chiết Khấu', 'Đơn Giá Sau Chiết Khấu', 'Số Tiền Chiết Khấu', 'Thành Tiền (VNĐ)', 'Diễn Giải Hạng Mục'],
  [_, _, _, _, _, 'Cao \r\n(m)', 'Ngang (m)', 'Sâu\r\n(m)'],
  ['I. TỦ BẾP'],
  [1, 'TỦ BẾP TRÊN nhôm kính', _, 'Md', 3.65, 0.72, 3.65, 0.38, 5800000, p(0), 5800000, 0, 21170000, 'Nhôm kính sơn màu'],
  [2, 'TỦ BẾP DƯỚI nhôm kính', _, 'Md', 3.45, 0.86, 3.45, 0.61, 6400000, p(0), 6400000, 0, 22080000, _],
  [3, 'Tủ gia vị', _, 'Bộ', _, _, _, _, 1500000, _, _, _, 'HỖ TRỢ'],
  [_, 'TỔNG CỘNG (1)', _, _, _, _, _, _, _, _, _, 0, 43250000],
  ['II. HẠNG MỤC ĐÁ + ỐP BẾP'],
  ['STT', 'TÊN SẢN PHẨM', _, 'ĐVT', 'Dài \r\n(m)', 'Cao \r\n(m)', 'Ngang (m)', 'Sâu\r\n(m)', 'Đơn Giá', '% Chiết Khấu', 'Đơn Giá Sau Chiết Khấu', 'Số Tiền Chiết Khấu', 'Thành Tiền (VNĐ)'],
  [1, 'Đá ốp bếp nhân tạo', _, 'Md', 3.4, _, _, 0.61, 2200000, p(0), 2200000, 0, 7480000, 'Dày 15mm'],
  [2, 'Kính ốp 8 ly', _, 'm2', 4, 0.7, _, _, 950000, p(0), 950000, 0, 2660000],   // 4 × 0,7 m² — lệch thành hệ số, không thành CK
  [_, 'TỔNG CỘNG (2)', _, _, _, _, _, _, _, _, _, _, 10140000],
  ['III. PHỤ KIỆN EUROGOOD'],
  ['STT', 'MÃ HÀNG', 'TÊN SẢN PHẨM', 'ĐVT', 'Số Lượng', _, _, _, 'Đơn Giá', '%Chiết khấu', 'Đơn Giá Sau Chiết Khấu', 'Số Tiền Chiết Khấu', 'Thành Tiền(VNĐ)'],
  [1, 'HF25', 'TAY NÂNG BLUM', 'Bộ', 1, _, _, _, 4444444, p(0.35), 2889000, 1556000, 2889000],
  [2, 'EUT9180VX', 'GIÁ BÁT ĐĨA DI ĐỘNG', 'Bộ', 2, _, _, _, 8890000, p(0.35), 5778500, 6223000, 11557000],
  [_, _, 'TỔNG CỘNG (3)', _, _, _, _, _, _, _, _, 7779000, 14446000],
  [_, 'TỔNG CỘNG (1+2+3):', _, _, _, _, _, _, _, _, _, _, 67836000],
  [_, 'CỌC ĐỢT 1 (50%)', _, _, _, _, _, _, _, _, _, _, 30000000, 'ĐÃ NHẬN'],
  [_, 'GHI CHÚ:'],
  [_, 'Bảo hành 5 năm'],
];
const MERGES = ['A7:A8', 'B7:C8', 'F7:H7', 'N10:N11', 'B9:N9'];

test('mẫu Vạn Phú Thành tự dựng: nhóm, SL theo Dài, khoá thành tiền, CK, hàng tặng, khách, cọc, lệch 0', () => {
  const wb = soTay(MAU, MERGES);
  assert.deepEqual(dsSheetBaoGia(XLSX, wb), [{ ten: 'Báo giá', giong_bao_gia: true }]);
  const r = docBaoGiaExcel(XLSX, wb);
  assert.equal(r.tieu_de, 'BẢNG BÁO GIÁ TỦ BẾP NHÔM');
  assert.deepEqual(r.khach, { ten: 'Anh Minh', sdt: '0909123456', dia_chi: '12 Lê Lợi, Q1' });
  assert.match(r.phu_trach, /Lan/); assert.match(r.phu_trach, /0912000111/);   // SĐT nhân viên không thành SĐT khách
  assert.deepEqual(r.nhom.map((g) => g.ten), ['I. TỦ BẾP', 'II. HẠNG MỤC ĐÁ + ỐP BẾP', 'III. PHỤ KIỆN EUROGOOD']);
  const theoNhom = (t) => r.dong.filter((d) => d.nhom === t);
  assert.equal(theoNhom('I. TỦ BẾP').length, 3);
  assert.equal(theoNhom('II. HẠNG MỤC ĐÁ + ỐP BẾP').length, 2);
  assert.equal(theoNhom('III. PHỤ KIỆN EUROGOOD').length, 2);

  const [tren, duoi, tang, da, kinh, tay, gia] = r.dong;
  assert.equal(tren.so_luong, 3.65); assert.equal(tren.don_gia, 5800000); assert.equal(tren.chiet_khau, 0);
  assert.equal(tren.he_so, 1); assert.equal(tren.thanh_tien_khoa, 21170000);
  assert.equal(tren.quy_cach, 'Ngang 3650 × Cao 720 × Sâu 380');
  assert.equal(duoi.so_luong, 3.45); assert.equal(duoi.thanh_tien_khoa, 22080000);
  assert.equal(duoi.mo_ta, 'Nhôm kính sơn màu');   // diễn giải gộp dọc chép xuống
  assert.equal(tang.tang, true); assert.equal(tang.don_gia, 1500000); assert.equal(tang.thanh_tien_khoa, null);
  assert.equal(da.so_luong, 3.4); assert.equal(da.thanh_tien_khoa, 7480000);
  assert.equal(kinh.so_luong, 1); assert.equal(kinh.chiet_khau, 0); assert.equal(kinh.he_so, 2.8); assert.equal(kinh.thanh_tien_khoa, 2660000);
  assert.equal(tay.ma, 'HF25'); assert.equal(tay.ten, 'TAY NÂNG BLUM'); assert.equal(tay.chiet_khau, 35); assert.equal(tay.thanh_tien_khoa, 2889000);
  assert.equal(gia.so_luong, 2); assert.equal(gia.chiet_khau, 35); assert.equal(gia.thanh_tien_khoa, 11557000);
  for (const d of r.dong) {
    assert.ok(d.so_luong > 0 && d.don_gia >= 0 && Number.isInteger(d.don_gia) && d.chiet_khau >= 0 && d.chiet_khau <= 100 && d.he_so > 0);
    assert.ok(d.ten.length <= 255 && d.don_vi.length <= 30);
  }

  assert.equal(r.tong_excel, 67836000); assert.equal(r.tong_dong, 67836000); assert.equal(r.lech, 0);
  assert.deepEqual(r.coc, [{ ten: 'CỌC ĐỢT 1 (50%)', so_tien: 30000000, da_nhan: true }]);
  assert.equal(r.ghi_chu, 'Bảo hành 5 năm');
  assert.deepEqual(r.canh_bao, []);
});

test('dòng SL 0 bị bỏ và có cảnh báo; tổng lệch thì báo lệch', () => {
  const wb = soTay([
    ['STT', 'TÊN HÀNG', 'ĐVT', 'SỐ LƯỢNG', 'ĐƠN GIÁ', 'THÀNH TIỀN'],
    [1, 'Bản lề', 'cái', 0, 50000, 0],
    [2, 'Ray trượt', 'bộ', 2, 300000, 600000],
    [_, 'TỔNG CỘNG', _, _, _, 650000],
  ], []);
  const r = docBaoGiaExcel(XLSX, wb);
  assert.equal(r.dong.length, 1);
  assert.equal(r.dong[0].ten, 'Ray trượt'); assert.equal(r.dong[0].don_vi, 'bộ');
  assert.equal(r.lech, 50000);
  assert.ok(r.canh_bao.some((c) => /Bản lề.*số lượng 0/.test(c)));
  assert.ok(r.canh_bao.some((c) => /lệch/.test(c)));
});

test('CK ở dòng tổng nhóm quy ra % cho cả nhóm, thành tiền khoá là số SAU CK', () => {
  const wb = soTay([
    ['STT', 'HẠNG MỤC', 'ĐVT', 'SL', 'ĐƠN GIÁ', 'THÀNH TIỀN'],
    ['I. TỦ ÁO'],
    [1, 'Tủ áo 3 cánh', 'cái', 1, 10000000, 10000000],
    [2, 'Tủ giày', 'cái', 1, 5000003, 5000003],
    [_, 'TỔNG TỦ', _, _, _, 15000003],
    [_, 'PHẦN TỦ CHIẾT KHẤU', _, _, _, 1500000],
    [_, 'TỔNG TỦ SAU CHIẾT KHẤU', _, _, _, 13500003],
  ], []);
  const r = docBaoGiaExcel(XLSX, wb);
  assert.equal(r.nhom[0].chiet_khau, 10);
  assert.deepEqual(r.dong.map((d) => d.chiet_khau), [10, 10]);
  assert.equal(r.dong[0].thanh_tien_khoa, 9000000);
  assert.equal(r.tong_excel, 13500003); assert.equal(r.lech, 0);   // làm tròn dồn vào dòng cuối của nhóm
});

test('file không có dòng tiêu đề → ném Error câu tiếng Việt', () => {
  const wb = soTay([['Danh sách việc'], ['a', 'b', 'c'], [1, 2, 3]], [], 'Sheet1');
  assert.deepEqual(dsSheetBaoGia(XLSX, wb), [{ ten: 'Sheet1', giong_bao_gia: false }]);
  assert.throws(() => docBaoGiaExcel(XLSX, wb), (e) => e instanceof Error && /không có dòng tiêu đề/.test(e.message) && /STT/.test(e.message));
  assert.throws(() => docBaoGiaExcel(XLSX, wb, 'Không có'), /không có sheet/i);
});

test('file mẫu thật QLCV1 (nếu có trên máy): đủ 3 nhóm, lệch 0', (t) => {
  if (!existsSync(FILE_THAT)) { t.skip('không có file mẫu thật'); return; }
  const r = docBaoGiaExcel(XLSX, XLSX.readFile(FILE_THAT, { cellFormula: false }));
  assert.equal(r.nhom.length, 3);
  for (const g of r.nhom) assert.ok(r.dong.some((d) => d.nhom === g.ten), `nhóm ${g.ten} không có dòng`);
  assert.ok(r.tong_excel > 0);
  assert.ok(Math.abs(r.lech) <= 1, `lệch ${r.lech}`);
});
