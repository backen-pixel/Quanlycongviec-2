// C-37 (màn xưởng và điện thoại): logic thuần, không gọi API — test ở manXuong.test.js.

/** Thẻ SX đang mở mà hạn thẻ rơi SAU ngày lắp hẹn khách: xưởng xong muộn hơn ngày đội tới lắp. */
export const sauNgayLap = (b) => !b.ket_thuc_luc && !!b.ngay_lap && !!b.han_chot && b.han_chot > b.ngay_lap;

/** Chuông của quản đốc: thẻ Sản xuất cần xử lý — lệnh chưa tiếp nhận trước, rồi thẻ quá hạn (quá lâu nhất trước).
 *  Mỗi thẻ một dòng (chờ tiếp nhận thắng quá hạn). hom: 'yyyy-mm-dd' giờ VN. */
export function nhacXuong(ds, hom) {
  const mo = (ds || []).filter((b) => !b.ket_thuc_luc);
  const cho = mo.filter((b) => b.tu_crm && !b.tiep_nhan_luc)
    .map((b) => ({ ...b, ly_do: 'cho_nhan' }));
  const tre = mo.filter((b) => !(b.tu_crm && !b.tiep_nhan_luc) && b.han_chot && b.han_chot < hom)
    .sort((a, b) => a.han_chot.localeCompare(b.han_chot))
    .map((b) => ({ ...b, ly_do: 'tre' }));
  return [...cho, ...tre];
}

/** Thanh nút dưới đáy điện thoại: mục "chinh" của phân hệ đang mở (tối đa 3).
 *  Ngoài phân hệ (App Hub): phân hệ công việc (Dự án, Sản xuất…) đứng trước Nhân sự / Hệ thống, để người xưởng luôn thấy Sản xuất. */
export function mucThanhDay(ds, hienTai) {
  if (hienTai) return hienTai.nhom.flatMap((n) => n.muc).filter((m) => m.chinh && m.to).slice(0, 3);
  const viec = (ph) => ph.ma === 'du_an' || !!ph.maModule;
  return [...ds.filter(viec), ...ds.filter((ph) => !viec(ph))].slice(0, 3).map((ph) => ({ to: ph.vao, nhan: ph.ten, icon: ph.icon }));
}
