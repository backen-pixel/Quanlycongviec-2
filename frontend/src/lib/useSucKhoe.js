import { useEffect, useState } from 'react';

/** Trạng thái máy chủ THẬT: gọi /api/suc-khoe mỗi 30 giây, đo thời gian phản hồi. */
export function useSucKhoe() {
  const [tt, setTt] = useState({ online: null, ms: null });
  useEffect(() => {
    let huy = false;
    async function do_() {
      const t = performance.now();
      try {
        const r = await fetch('/api/suc-khoe', { cache: 'no-store' });
        if (!huy) setTt({ online: r.ok, ms: Math.round(performance.now() - t) });
      } catch {
        if (!huy) setTt({ online: false, ms: null });
      }
    }
    do_();
    const id = setInterval(do_, 30_000);
    return () => { huy = true; clearInterval(id); };
  }, []);
  return tt;
}
