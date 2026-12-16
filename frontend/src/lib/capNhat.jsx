/**
 * Tự cập nhật khi Render deploy bản mới (không phải xoá cache / cookie):
 *   · Mỗi bản build có mã __PHIEN_BAN__ và tệp /phien-ban.json cùng mã (vite.config.js).
 *   · Hỏi /phien-ban.json (không cache) mỗi 2 phút, khi quay lại tab, khi cửa sổ được chọn. Khác mã = có bản mới.
 *   · Có bản mới: tab đang ẩn → tải lại ngay; đang dùng → hiện dải "Đã có bản cập nhật mới" + nút Cập nhật,
 *     và tự tải lại ở lần chuyển trang kế tiếp (chỗ an toàn, không đang gõ dở trong hộp).
 *   · Tải mảnh mã (chunk) lỗi vì bản cũ đã bị thay → tải lại một lần.
 *   Máy dev (vite dev) không chạy.
 */
import { useEffect, useRef, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { RefreshCw } from 'lucide-react';

const MOI_MS = 2 * 60 * 1000;
const DANG_CHAY = typeof __PHIEN_BAN__ !== 'undefined' ? __PHIEN_BAN__ : null;   // eslint-disable-line no-undef

/** Mã bản đang có trên máy chủ, hoặc null khi lỗi mạng / máy dev. */
export async function phienBanMayChu() {
  try {
    const r = await fetch(`/phien-ban.json?t=${Date.now()}`, { cache: 'no-store' });
    if (!r.ok) return null;
    return (await r.json()).phien_ban || null;
  } catch { return null; }
}

/** true khi máy chủ đã có bản khác bản đang chạy (bỏ qua khi chưa biết). */
export const coBanMoi = (dangChay, mayChu) => !!dangChay && !!mayChu && dangChay !== mayChu;

export function TuCapNhat() {
  const [moi, setMoi] = useState(false);
  const { pathname } = useLocation();
  const dauTien = useRef(pathname);

  useEffect(() => {
    if (import.meta.env.DEV || !DANG_CHAY) return undefined;
    let tat = false;
    const kiem = async () => {
      const v = await phienBanMayChu();
      if (tat || !coBanMoi(DANG_CHAY, v)) return;
      if (document.visibilityState === 'hidden') window.location.reload();
      else setMoi(true);
    };
    const khiHien = () => { if (document.visibilityState === 'visible') kiem(); };
    const id = setInterval(kiem, MOI_MS);
    document.addEventListener('visibilitychange', khiHien);
    window.addEventListener('focus', kiem);
    window.addEventListener('qlcv-kiem-phien-ban', kiem);   // gọi tay khi cần kiểm ngay
    // Bản cũ đã bị thay: mảnh mã cũ không còn → tải lại (mỗi phiên tab tối đa một lần, tránh lặp vô hạn)
    const loiManh = (e) => {
      try { if (sessionStorage.getItem('qlcv-tai-lai-manh')) return; sessionStorage.setItem('qlcv-tai-lai-manh', '1'); } catch { return; }
      e.preventDefault(); window.location.reload();
    };
    window.addEventListener('vite:preloadError', loiManh);
    // chạy ổn 30 giây sau khi tải → cho phép lần deploy sau tự tải lại tiếp
    const xoaCo = setTimeout(() => { try { sessionStorage.removeItem('qlcv-tai-lai-manh'); } catch { /* chặn lưu */ } }, 30000);
    return () => {
      tat = true; clearInterval(id); clearTimeout(xoaCo);
      document.removeEventListener('visibilitychange', khiHien);
      window.removeEventListener('focus', kiem);
      window.removeEventListener('qlcv-kiem-phien-ban', kiem);
      window.removeEventListener('vite:preloadError', loiManh);
    };
  }, []);

  // đã có bản mới + người dùng chuyển sang trang khác → tải lại ở trang đó
  useEffect(() => {
    if (moi && pathname !== dauTien.current) window.location.reload();
    dauTien.current = pathname;
  }, [moi, pathname]);

  if (!moi) return null;
  return (
    <div role="status" className="fixed bottom-4 left-1/2 z-[60] flex -translate-x-1/2 items-center gap-3 rounded-full bg-navy-900 py-2 pl-4 pr-2 text-[13px] font-semibold text-white shadow-lg">
      Đã có bản cập nhật mới
      <button type="button" onClick={() => window.location.reload()} className="flex items-center gap-1.5 rounded-full bg-accent-600 px-3 py-1.5 hover:bg-accent-700">
        <RefreshCw className="size-3.5" aria-hidden />Cập nhật</button>
    </div>
  );
}
