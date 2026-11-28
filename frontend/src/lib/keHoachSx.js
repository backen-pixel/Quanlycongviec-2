// Lịch lùi từ ngày lắp (270, theo QLCV1 "Lịch theo lắp"): hạn của thẻ ở mỗi cột Sản xuất = ngày lắp − số ngày cài ở cột (Cài đặt → Hạn xử lý).
import { congNgay } from './lichLap.js';

/** buoc: [{ ten, so_ngay_truoc_lap }] theo thứ tự cột; chỉ cột có số ngày. daQua = hạn trước hôm nay (xưởng đã trễ ngay khi nhận). */
export function lichLui(buoc, ngayLap, homNay) {
  if (!ngayLap) return [];
  return (buoc || []).filter((b) => b.so_ngay_truoc_lap != null)
    .map((b) => { const ngay = congNgay(ngayLap, -b.so_ngay_truoc_lap); return { ten: b.ten, so_ngay: b.so_ngay_truoc_lap, ngay, daQua: ngay < homNay }; });
}
