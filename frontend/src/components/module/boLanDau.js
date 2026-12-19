/**
 * Bọc hàm tải lại của kênh realtime: bỏ ĐÚNG MỘT lần gọi đầu nếu nó tới trong `ms` kể từ lúc tạo (lần "vừa vào kênh" của
 * useBangRealtime, trùng với lần tải lúc mở màn). Mọi lần sau — thẻ đổi, vào lại kênh, tải dự phòng mỗi phút — gọi thật.
 * Vào kênh chậm hơn `ms` thì vẫn tải lại (khoảng hở lớn, có thể đã sót thay đổi).
 * shortcut: thẻ người khác đổi trong khoảng giữa lần tải đầu và lúc vào kênh (dưới ~2 giây) không được tải lại ngay;
 * nếu thành vấn đề thì cho useBangRealtime vào kênh trước rồi mới tải lần đầu.
 */
export function boLanDau(tai, ms = 10000, gio = Date.now) {
  let dau = gio();
  return () => { const d = dau; dau = null; if (d != null && gio() - d < ms) return; tai(); };
}
