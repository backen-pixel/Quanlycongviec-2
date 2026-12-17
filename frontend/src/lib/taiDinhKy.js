import { useEffect } from 'react';

/**
 * Nhịp tải lại dùng chung cho các chuông và chỗ hỏi máy chủ theo chu kỳ:
 *   · tải ngay lúc gắn;
 *   · tải lại mỗi `ms` CHỈ khi tab đang hiện (tab ẩn không ai nhìn con số → không hỏi);
 *   · tab hiện lại: lần tải cuối đã quá `ms`, hoặc có tin tới lúc ẩn → tải ngay;
 *   · sự kiện `suKien` trên window (tin realtime): gom `gom` ms rồi tải MỘT lần (một thao tác hay phát vài tin liền nhau).
 * Trả hàm dọn. Không phụ thuộc React để test được (doc / win truyền vào).
 */
export function taoNhip(tai, { ms, suKien, gom = 400, doc = document, win = window } = {}) {
  let cuoi = 0; let no = false; let hen;
  const an = () => doc.visibilityState === 'hidden';
  const chay = () => { no = false; cuoi = Date.now(); tai(); };
  const khiTin = () => { if (an()) { no = true; return; } clearTimeout(hen); hen = setTimeout(chay, gom); };
  const khiHien = () => { if (!an() && (no || Date.now() - cuoi >= ms)) chay(); };
  chay();
  const nhip = setInterval(() => { if (!an()) chay(); }, ms);
  doc.addEventListener('visibilitychange', khiHien);
  if (suKien) win.addEventListener(suKien, khiTin);
  return () => {
    clearInterval(nhip); clearTimeout(hen);
    doc.removeEventListener('visibilitychange', khiHien);
    if (suKien) win.removeEventListener(suKien, khiTin);
  };
}

/** Bản hook: `tai` phải ổn định (useCallback); đổi `tai` thì nhịp dựng lại và tải ngay. */
export function useTaiDinhKy(tai, ms, suKien) {
  useEffect(() => taoNhip(tai, { ms, suKien }), [tai, ms, suKien]);
}
