import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { createClient } from '@supabase/supabase-js';
import api, { lamMoiPhien, layToken } from './api';
import { useAuth } from './auth';

// Một client Realtime cho cả app (chỉ dùng kênh; dữ liệu đi qua API của mình).
let clientHua = null;
export function layClient() {
  // accessToken: realtime lấy token của mình ở MỖI lần vào kênh. Không truyền thì supabase-js tự thay bằng khoá công khai
  // từ kênh thứ hai trở đi → kênh riêng tư bị từ chối.
  clientHua ||= api.get('/chat/cau-hinh').then(({ data }) => createClient(data.url, data.key, { accessToken: async () => layToken() }))
    .catch((e) => { clientHua = null; throw e; });   // lỗi mạng lúc lấy cấu hình: lần gọi sau thử lại, không giữ lỗi tới khi tải lại trang
  return clientHua;
}
const hetHanSau = (token) => { try { return JSON.parse(atob(token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/'))).exp * 1000 - Date.now(); } catch { return 0; } };

// Xem trước một tin (danh sách hội thoại, thông báo)
export const xemTruoc = (t) => (t.thu_hoi_luc ? 'Tin nhắn đã được thu hồi' : t.noi_dung
  || (t.tep?.length ? ((t.tep[0].loai || '').startsWith('image/') ? '🖼 Ảnh' : `📎 ${t.tep[0].ten}`) : ''));

// Tiếng "ting" ngắn khi có tin mới lúc không xem (không cần tệp âm thanh)
function ting() {
  try {
    const C = window.AudioContext || window.webkitAudioContext; const a = new C(); const o = a.createOscillator(); const g = a.createGain();
    o.frequency.value = 880; g.gain.setValueAtTime(0.08, a.currentTime); g.gain.exponentialRampToValueAtTime(0.0001, a.currentTime + 0.25);
    o.connect(g).connect(a.destination); o.start(); o.stop(a.currentTime + 0.25); o.onended = () => a.close();
  } catch { /* trình duyệt chặn âm thanh khi chưa tương tác */ }
}

const ChatCtx = createContext(null);
export const useChat = () => useContext(ChatCtx);

/**
 * Trạng thái chat dùng chung: danh sách hội thoại, số chưa đọc, ai đang online, hội thoại đang mở.
 * Tin mới tới qua kênh riêng "nv:<tôi>"; vào lại kênh (mất mạng, đổi token) thì tải lại danh sách để không sót.
 */
export function ChatProvider({ children }) {
  const { toi } = useAuth();
  const toiId = toi?.nhan_vien?.id;
  const hstId = toi?.nhan_vien?.he_sinh_thai_id;
  const [ds, setDs] = useState(null);
  const [online, setOnline] = useState(() => new Set());
  const [mo, setMo] = useState(false);         // bảng chat đang mở
  const [dangXem, setDangXem] = useState(null); // id hội thoại đang mở
  const nghe = useRef(new Set());              // cửa sổ hội thoại đăng ký nhận tin mới
  const dangXemRef = useRef(null);
  dangXemRef.current = mo ? dangXem : null;

  const taiDs = useCallback(() => api.get('/chat').then((r) => setDs(r.data)).catch(() => {}), []);

  const xuLyTinMoi = useCallback((tin) => {
    const cuaToi = tin.nguoi_gui === toiId;
    const dangDoc = dangXemRef.current === tin.hoi_thoai_id && document.visibilityState === 'visible';
    setDs((x) => {
      if (!x || !x.some((h) => h.id === tin.hoi_thoai_id)) { taiDs(); return x; }
      return x.map((h) => (h.id !== tin.hoi_thoai_id ? h : { ...h, tin_cuoi: xemTruoc(tin).slice(0, 200), tin_cuoi_luc: tin.tao_luc,
        tin_cuoi_cua_toi: cuaToi, chua_doc: cuaToi || dangDoc ? 0 : (h.chua_doc || 0) + 1 }))
        .sort((a, b) => String(b.tin_cuoi_luc || '').localeCompare(String(a.tin_cuoi_luc || '')));
    });
    nghe.current.forEach((f) => f(tin, 'moi'));
    if (!cuaToi && dangDoc) api.post(`/chat/${tin.hoi_thoai_id}/da-doc`).catch(() => {});
    // không đang xem cuộc trò chuyện này → tiếng báo + thông báo trình duyệt (nếu đã cho phép)
    if (!cuaToi && !dangDoc && tin.loai !== 'he_thong') {
      ting();
      if ('Notification' in window && Notification.permission === 'granted') {
        const nhacToi = (tin.nhac_ten || []).includes(toiId);
        const tb = new Notification(nhacToi ? `${tin.ten_nguoi_gui} đã nhắc đến bạn` : tin.ten_nguoi_gui, { body: xemTruoc(tin).slice(0, 140), tag: tin.hoi_thoai_id });
        tb.onclick = () => { window.focus(); setDangXem(tin.hoi_thoai_id); setMo(true); tb.close(); };
      }
    }
  }, [toiId, taiDs]);
  const xuLyCapNhat = useCallback((tin) => {
    nghe.current.forEach((f) => f(tin, 'cap_nhat'));
    if (tin.thu_hoi_luc) setDs((x) => x?.map((h) => (h.id === tin.hoi_thoai_id && h.tin_cuoi_luc === tin.tao_luc ? { ...h, tin_cuoi: 'Tin nhắn đã được thu hồi' } : h)));
  }, []);
  const xuLyHoiThoai = useCallback(({ hoi_thoai_id: id }) => { taiDs(); nghe.current.forEach((f) => f({ hoi_thoai_id: id }, 'hoi_thoai')); }, [taiDs]);
  const xuLyRoiNhom = useCallback(({ hoi_thoai_id: id }) => {
    setDs((x) => x?.filter((h) => h.id !== id));
    setDangXem((d) => (d === id ? null : d));
  }, []);

  const xuLyDaDoc = useCallback(({ hoi_thoai_id: id, nv, luc }) => {
    setDs((x) => x?.map((h) => (h.id !== id ? h : nv === toiId ? { ...h, chua_doc: 0, doc_den_luc: luc } : { ...h, doi_phuong_doc_luc: luc })));
  }, [toiId]);

  // Kênh riêng + online
  useEffect(() => {
    if (!toiId || !hstId) return undefined;
    let huy = false; let sb; let kenh; let kenhHst; let hen;
    (async () => {
      sb = await layClient();
      if (huy) return;
      if (hetHanSau(layToken()) < 120000) await lamMoiPhien().catch(() => {});
      if (huy) return;   // đã rời trong lúc làm mới phiên: không mở kênh (không còn ai đóng)
      kenh = sb.channel(`nv:${toiId}`, { config: { private: true } })
        .on('broadcast', { event: 'tin_moi' }, ({ payload }) => xuLyTinMoi(payload.tin))
        .on('broadcast', { event: 'da_doc' }, ({ payload }) => xuLyDaDoc(payload))
        .on('broadcast', { event: 'cap_nhat_tin' }, ({ payload }) => xuLyCapNhat(payload.tin))
        .on('broadcast', { event: 'hoi_thoai' }, ({ payload }) => xuLyHoiThoai(payload))
        .on('broadcast', { event: 'roi_nhom' }, ({ payload }) => xuLyRoiNhom(payload))
        // thông báo quy trình (023) đi chung kênh riêng; chuông tự tải lại
        .on('broadcast', { event: 'thong_bao' }, ({ payload }) => window.dispatchEvent(new CustomEvent('thong-bao-moi', { detail: payload })))
        .subscribe((s) => { if (s === 'SUBSCRIBED') taiDs(); });
      kenhHst = sb.channel(`hst:${hstId}`, { config: { private: true, presence: { key: toiId } } })
        .on('presence', { event: 'sync' }, () => setOnline(new Set(Object.keys(kenhHst.presenceState()))))
        // Hộp thư mạng xã hội (035): DB chỉ phát mã hội thoại vừa có tin / đổi trạng thái → màn Nhắn tin tự tải lại qua API
        .on('broadcast', { event: 'hop_thu' }, ({ payload }) => window.dispatchEvent(new CustomEvent('hop-thu-doi', { detail: payload })))
        .subscribe(async (s) => { if (s === 'SUBSCRIBED') await kenhHst.track({ tu: Date.now() }); });
      // token sống 1 giờ: làm mới trước khi hết hạn để kênh không bị ngắt
      const kiem = async () => { if (hetHanSau(layToken()) < 300000) await lamMoiPhien().catch(() => {}); hen = setTimeout(kiem, 60000); };
      hen = setTimeout(kiem, 60000);
    })();
    const doiToken = () => { if (sb) sb.realtime.setAuth(); };   // gọi lại accessToken → đẩy token mới cho các kênh đang mở
    window.addEventListener('phien-moi', doiToken);
    return () => {
      huy = true; clearTimeout(hen); window.removeEventListener('phien-moi', doiToken);
      if (sb) { if (kenh) sb.removeChannel(kenh); if (kenhHst) sb.removeChannel(kenhHst); }
    };
  }, [toiId, hstId, xuLyTinMoi, xuLyDaDoc, xuLyCapNhat, xuLyHoiThoai, xuLyRoiNhom, taiDs]);

  // tin tới lúc tab ẩn: quay lại tab mà đang mở đúng hội thoại đó thì coi như đã đọc
  useEffect(() => {
    const f = () => {
      const id = dangXemRef.current;
      if (document.visibilityState !== 'visible' || !id) return;
      setDs((x) => {
        if (!x?.some((h) => h.id === id && h.chua_doc > 0)) return x;
        api.post(`/chat/${id}/da-doc`).catch(() => {});
        return x.map((h) => (h.id === id ? { ...h, chua_doc: 0 } : h));
      });
    };
    document.addEventListener('visibilitychange', f);
    return () => document.removeEventListener('visibilitychange', f);
  }, []);

  const tongChuaDoc = useMemo(() => (ds || []).reduce((a, h) => a + (h.chua_doc > 0 ? 1 : 0), 0), [ds]);
  // số hội thoại có tin chưa đọc lên tiêu đề tab
  useEffect(() => {
    const goc = document.title.replace(/^\(\d+\+?\) /, '');
    document.title = tongChuaDoc ? `(${tongChuaDoc}) ${goc}` : goc;
  }, [tongChuaDoc]);

  const giaTri = useMemo(() => ({
    ds, taiDs, online, tongChuaDoc, toiId, mo, setMo, dangXem, setDangXem, layClient,
    nghe: (f) => { nghe.current.add(f); return () => nghe.current.delete(f); },
    daDoc: (id) => { setDs((x) => x?.map((h) => (h.id === id ? { ...h, chua_doc: 0 } : h))); return api.post(`/chat/${id}/da-doc`).catch(() => {}); },
    moVoi: async (nvId) => { const { data } = await api.post('/chat/truc-tiep', { nhan_vien_id: nvId }); await taiDs(); setDangXem(data.id); setMo(true); },
  }), [ds, taiDs, online, tongChuaDoc, toiId, mo, dangXem]);
  return <ChatCtx.Provider value={giaTri}>{children}</ChatCtx.Provider>;
}
