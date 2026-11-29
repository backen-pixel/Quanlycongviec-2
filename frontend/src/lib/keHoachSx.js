// Lịch lùi từ ngày lắp (270, theo QLCV1 "Lịch theo lắp"): hạn của thẻ ở mỗi cột Sản xuất = ngày lắp − số ngày cài ở cột (Cài đặt → Hạn xử lý).
import { congNgay } from './lichLap.js';

/** buoc: [{ id?, ten, so_ngay_truoc_lap }] theo thứ tự cột; chỉ cột có số ngày. daQua = hạn trước hôm nay (xưởng đã trễ ngay khi nhận). */
export function lichLui(buoc, ngayLap, homNay) {
  if (!ngayLap) return [];
  return (buoc || []).filter((b) => b.so_ngay_truoc_lap != null)
    .map((b) => { const ngay = congNgay(ngayLap, -b.so_ngay_truoc_lap); return { id: b.id, ten: b.ten, so_ngay: b.so_ngay_truoc_lap, ngay, daQua: ngay < homNay }; });
}

/** 277: lịch công đoạn của MỘT thẻ — cột đã qua (trước cột đang đứng) = xong, cột đang đứng / sau mà hạn đã qua = trễ. */
export function lichCongDoan(buoc, hienTai, ngayLap, homNay) {
  const iHt = buoc.findIndex((b) => b.id === hienTai);
  return lichLui(buoc, ngayLap, homNay).map((r) => {
    const i = buoc.findIndex((b) => b.id === r.id);
    const xong = iHt >= 0 && i < iHt;
    return { ...r, dang: r.id === hienTai, xong, tre: !xong && r.daQua };
  });
}
