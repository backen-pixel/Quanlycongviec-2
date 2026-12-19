import { useEffect, useState } from 'react';
import { taoNhip } from './taiDinhKy';

/** Trạng thái máy chủ THẬT: gọi /api/suc-khoe mỗi 30 giây khi tab đang hiện (hiện lại thì đo ngay), đo thời gian phản hồi. */
export function useSucKhoe() {
  const [tt, setTt] = useState({ online: null, ms: null });
  useEffect(() => {
    let huy = false;
    async function do_() {
      // hỏng lần đầu thì hỏi lại sau 2 giây rồi mới báo "Mất kết nối" — máy chủ khởi động lại vài giây không tính là mất kết nối
      for (let lan = 0; lan < 2 && !huy; lan++) {
        if (lan) await new Promise((r) => setTimeout(r, 2000));
        const t = performance.now();
        try {
          const r = await fetch('/api/suc-khoe', { cache: 'no-store' });
          if (r.ok) { if (!huy) setTt({ online: true, ms: Math.round(performance.now() - t) }); return; }
        } catch { /* hỏi lại một lần */ }
      }
      if (!huy) setTt({ online: false, ms: null });
    }
    const don = taoNhip(do_, { ms: 30_000 });
    return () => { huy = true; don(); };
  }, []);
  return tt;
}
