/** Ô phát sinh liên vai (538): nhãn, màu, quá hạn, sắp xếp. Máy chủ quyết trạng thái — ở đây chỉ hiển thị. */
export const VAI_O = {
  sale_y_khach: 'Sale – lấy ý khách', ke_toan: 'Kế toán – thu tiền', xuong: 'Xưởng',
  lich_lap: 'Lịch lắp', sale_gia_han: 'Sale – gia hạn', sale_bao_khach: 'Sale – báo khách',
};
/** Vai người dùng tự thêm được. */
export const VAI_THEM = ['ke_toan', 'xuong', 'lich_lap', 'sale_bao_khach'];
export const TRANG_THAI_O = {
  chua_xem: ['Chưa xem', 'vang'], dang_lam: ['Đang làm', 'lam'], xong: ['Xong', 'xanh'], khong_can: ['Không cần làm', 'xam'],
};
export const oDong = (o) => o.trang_thai === 'xong' || o.trang_thai === 'khong_can';
export const oMo = (o) => !oDong(o);
export const quaHan = (o, hom) => !!o.han && oMo(o) && String(o.han).slice(0, 10) < hom;
/** Ô mở trước (quá hạn lên đầu), ô đóng sau; không đổi mảng gốc. */
export function sapO(ds = [], hom = '') {
  const diem = (o) => (oDong(o) ? 2 : quaHan(o, hom) ? 0 : 1);
  return [...ds].sort((a, b) => diem(a) - diem(b));
}
/** Vai còn thêm được: bỏ vai đã có ô mở. */
export const vaiConThem = (ds = []) => VAI_THEM.filter((v) => !ds.some((o) => o.vai === v && oMo(o)));
