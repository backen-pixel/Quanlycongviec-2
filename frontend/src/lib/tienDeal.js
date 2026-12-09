// Cảnh báo / gộp tiền theo deal ở giao diện (bai-hoc-2 5.1 #5, #13). Chỉ đọc số máy chủ đã trả theo quyền — không tính lại công nợ.

/** Công nợ gộp theo deal: ds = dòng ds_chung_tu (hoá đơn còn chênh, gồm hoá đơn giảm âm). homNay 'YYYY-MM-DD'.
 *  533: dòng có dot_han / dot_qua_han của deal (đợt thanh toán, trừ dần theo hạn như trang Hạn) — hạn và quá hạn tính cả đợt, không chỉ hạn hoá đơn.
 *  → [{ ban_ghi_id, the_so, tieu_de, khach, phu_trach, hd: [...], tong, con_no, han (sớm nhất còn nợ), qua_han, so_qua }] — nợ nhiều trước. */
export function gopCongNo(ds = [], homNay) {
  const m = new Map();
  for (const x of ds) {
    if (!m.has(x.ban_ghi_id)) {
      m.set(x.ban_ghi_id, { ban_ghi_id: x.ban_ghi_id, the_so: x.the_so, tieu_de: x.tieu_de, khach: x.khach, phu_trach: x.phu_trach,
        hd: [], tong: 0, con_no: 0, han: null, qua_han: false, so_qua: 0, qua_hd: 0, qua_dot: 0 });
    }
    const g = m.get(x.ban_ghi_id);
    const no = Number(x.con_no) || 0;
    g.hd.push(x); g.tong += Number(x.tong_tien) || 0; g.con_no += no;
    if (no > 0 && x.han && (!g.han || x.han < g.han)) g.han = x.han;
    if (no > 0 && x.han && x.han < homNay) g.qua_hd += no;
    if (x.dot_han && (!g.han || x.dot_han < g.han)) g.han = x.dot_han;
    g.qua_dot = Math.max(g.qua_dot, Number(x.dot_qua_han) || 0);
  }
  const kq = [...m.values()];
  for (const g of kq) {
    g.so_qua = g.con_no > 0 ? Math.min(g.con_no, Math.max(g.qua_hd, g.qua_dot)) : 0;
    g.qua_han = g.so_qua > 0 || (g.con_no > 0 && !!g.han && g.han < homNay);
    delete g.qua_hd; delete g.qua_dot;
  }
  return kq.sort((a, b) => b.con_no - a.con_no || String(a.tieu_de).localeCompare(String(b.tieu_de)));
}

/** Số hoá đơn "chính" chưa huỷ của deal (lập từ đơn hàng — có goc_id). Hoá đơn phát sinh / điều chỉnh không có goc_id nên không đếm. */
export const soHoaDonChinh = (chungTu = []) => chungTu.filter((x) => x.loai === 'hoa_don' && x.trang_thai !== 'huy' && x.goc_id).length;

/** Khoản thu sắp ghi giống hệt một khoản đã có của deal (cùng số tiền, ngày, hình thức — K-19). thu = `thu` của ds_chung_tu_ban_ghi.
 *  560: khoản đã đảo không tính là trùng (ghi lại đúng khoản sau khi đảo là việc thường). */
export const trungKhoanThu = (thu = [], { so_tien: soTien, ngay, hinh_thuc: hinhThuc }) =>
  thu.find((k) => !k.da_dao && Number(k.so_tien) === Number(soTien) && k.ngay === ngay && k.hinh_thuc === hinhThuc);

/** Phát sinh sắp ghi trùng một dòng đã có (cùng loại, cùng ngày, cùng số tiền có dấu; số null = không phí). Trả dòng trùng hoặc undefined. */
export function trungPhatSinh(ds = [], { loai, ngay, so_tien: soTien = null, giam = false }) {
  const tien = soTien == null ? null : (giam ? -1 : 1) * Math.round(Number(soTien));
  return ds.find((p) => p.loai === loai && p.ngay === ngay && (p.so_tien == null ? null : Number(p.so_tien)) === tien);
}
