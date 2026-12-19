import { useEffect, useRef, useState } from 'react';
import { layClient } from './chat';

const HET_KEO = 60000;   // "đang kéo" quá 1 phút (mất dragend, tab treo) thì thôi hiện
const DU_PHONG = 60000;  // mất kênh: tải lại mỗi phút cho tới khi vào lại
const tabId = Math.random().toString(36).slice(2);   // presence theo từng tab: cùng một người mở hai tab vẫn thấy nhau

/**
 * Kanban realtime (283): kênh riêng tư "bang:<công ty>:<module>".
 * - DB phát 'the_doi' (chỉ mã thẻ) → gom 0,8 giây rồi gọi taiLai() — tải qua API nên RLS vẫn lọc.
 * - Presence: tab này báo thẻ đang xem / đang kéo. Trả { [id thẻ]: [{ key, ten, keo }] } của các tab khác.
 */
export function useBangRealtime({ congTyId, moduleId, ten, xem, keo, taiLai }) {
  const [khac, setKhac] = useState({});
  const taiRef = useRef(taiLai);
  taiRef.current = taiLai;
  const baoRef = useRef(() => {});
  const ttRef = useRef({});
  ttRef.current = { ten, xem: xem || null, keo: keo || null };

  useEffect(() => {
    if (!congTyId || !moduleId) return undefined;
    let huy = false; let sb; let kenh; let hen; let vao = false;
    const gom = () => { clearTimeout(hen); hen = setTimeout(() => taiRef.current?.(), 800); };
    const tinh = () => {
      if (!kenh) return;
      const m = {}; const bay = Date.now();
      Object.entries(kenh.presenceState()).forEach(([key, ds]) => {
        const p = ds[ds.length - 1];
        if (key === tabId || !p) return;
        const dangKeo = p.keo && bay - p.luc < HET_KEO ? p.keo : null;
        if (dangKeo) (m[dangKeo] ||= []).push({ key, ten: p.ten, keo: true });
        if (p.xem && p.xem !== dangKeo) (m[p.xem] ||= []).push({ key, ten: p.ten, keo: false });
      });
      setKhac((cu) => (JSON.stringify(cu) === JSON.stringify(m) ? cu : m));   // không ai đổi gì thì giữ nguyên, khỏi vẽ lại cả bảng mỗi nhịp
    };
    baoRef.current = () => { if (vao) kenh.track({ ...ttRef.current, luc: Date.now() }).catch(() => {}); };
    (async () => {
      sb = await layClient().catch(() => null);
      if (huy || !sb) return;
      kenh = sb.channel(`bang:${congTyId}:${moduleId}`, { config: { private: true, presence: { key: tabId } } })
        .on('broadcast', { event: 'the_doi' }, gom)
        .on('presence', { event: 'sync' }, tinh)
        .subscribe((s) => {
          vao = s === 'SUBSCRIBED';
          if (vao) { gom(); baoRef.current(); }   // vào (lại) kênh: tải lại để không sót thay đổi lúc mất kết nối
        });
    })();
    const nhip = setInterval(tinh, 15000);   // tắt "đang kéo" quá hạn
    // tab ẩn thì không tải dự phòng (cả bảng thẻ, vài trăm kB): hiện lại, vào lại kênh là tải; chưa vào được thì nhịp kế tiếp tải
    const duPhong = setInterval(() => { if (!vao && !document.hidden) taiRef.current?.(); }, DU_PHONG);
    return () => {
      huy = true; clearTimeout(hen); clearInterval(nhip); clearInterval(duPhong); baoRef.current = () => {};
      if (sb && kenh) sb.removeChannel(kenh);
      setKhac({});
    };
  }, [congTyId, moduleId]);

  useEffect(() => { baoRef.current(); }, [ten, xem, keo]);
  return khac;
}
