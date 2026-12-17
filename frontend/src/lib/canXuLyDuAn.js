// Tab "Cần xử lý" của trang một dự án (docs/36 D5): gom việc phải làm ngay từ dữ liệu ĐÃ CÓ quyền — không gọi gì thêm, không đoán.
//   d = chi_tiet_du_an (285) · truc = luoi_truc_du_an (609, null khi chưa tải / lỗi) · dieuKien = dieu_kien_chang (608, null khi lỗi) ·
//   tien = tien_du_an (286, null khi không xem được tiền). Hàm thuần → [{ loai, muc: 'do' | 'vang', ... }], đỏ trước.
import { quaHanViec } from './dieuKhienDuAn.js';
import { chang7ChiTiet } from './duAnChiTiet.js';
import { dotQuaHan } from './dotCoc.js';
import { changHienTai, vatTuTre } from './trucChinh.js';

export function canXuLy(d, { truc, dieuKien, tien, hom }) {
  const ds = [];
  for (const x of d.the) {   // lệnh Sản xuất / Lắp đặt chưa được nhận (260, 262)
    if (['san_xuat', 'ldvc'].includes(x.module_ma) && !x.ket_thuc_luc && !x.tiep_nhan_luc) ds.push({ loai: 'chua_nhan', muc: 'do', the: x });
  }
  for (const v of d.viec) {
    if (v.xong) continue;
    const qua = quaHanViec(v, hom);
    if (qua || v.dang_chan) ds.push({ loai: 'viec', muc: qua ? 'do' : 'vang', viec: v, qua, chan: !!v.dang_chan });
  }
  for (const y of truc?.vat_tu || []) {
    const tre = vatTuTre(y, hom);
    if (tre) ds.push({ loai: 'vat_tu', muc: 'do', vat_tu: y, tre });
  }
  if (truc && dieuKien) {   // còn thiếu để qua chặng đang làm (608 — chỉ nhắc)
    for (const x of dieuKien[changHienTai(chang7ChiTiet(d), truc.chang_deal)] || []) {
      if (!x.dat) ds.push({ loai: 'thieu', muc: x.muc === 'chan' ? 'do' : 'vang', dk: x });
    }
  }
  if (tien?.dot) {
    for (const i of dotQuaHan(tien.dot, tien.da_thu, hom)) ds.push({ loai: 'dot', muc: 'do', dot: tien.dot[i] });
  }
  return ds.sort((a, b) => (a.muc === 'do' ? 0 : 1) - (b.muc === 'do' ? 0 : 1));   // sort ổn định: giữ thứ tự loại trong cùng mức
}
