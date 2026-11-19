/**
 * Hộp thư mạng xã hội (033): danh sách hội thoại (tìm, lọc chưa đọc) + khung chat, trả lời khách ngay trong QLCV2.
 * Realtime (035): DB phát mã hội thoại vừa có tin qua kênh hst → sự kiện "hop-thu-doi" → tải lại ngay. Tải lại mỗi 60 giây làm dự phòng.
 * Ô trả lời khoá khi: không có quyền sửa thẻ, kết nối Trang hỏng, hoặc quá khung trả lời từ tin cuối của khách (Facebook 24 giờ, Zalo 7 ngày).
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { AlertTriangle, ArrowLeft, Clock, ExternalLink, Loader2, Paperclip, Search, Send } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { BaoLoi, Nhan } from '../HuyHieu';
import HopLoc from '../HopLoc';
import { kenhCua } from './kenh';

const MOI_MS = 60000;   // dự phòng khi mất kênh realtime

/** Tải ngay, định kỳ (dự phòng), và gọi khiDoi khi có tín hiệu realtime khớp nghe(detail). */
function useTaiDinhKy(fn, deps, nghe = () => true, khiDoi = fn) {
  useEffect(() => {
    fn();
    const h = setInterval(() => { if (!document.hidden) fn(); }, MOI_MS);
    const xuLy = (e) => { if (nghe(e.detail || {})) khiDoi(); };
    window.addEventListener('hop-thu-doi', xuLy);
    return () => { clearInterval(h); window.removeEventListener('hop-thu-doi', xuLy); };
  }, deps); // eslint-disable-line react-hooks/exhaustive-deps
}

function KhungChat({ id, quayLai, daDoi }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [chu, setChu] = useState('');
  const [dang, setDang] = useState(false);
  const cuoi = useRef(null);
  const tai = useCallback(() => api.get(`/hop-thu/${id}`).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e))), [id]);
  // tin mới của chính hội thoại đang mở: tải lại và đánh dấu đã đọc luôn (đang xem thì không tính là chưa đọc)
  const taiVaDoc = useCallback(() => tai().then(() => api.post(`/hop-thu/${id}/da-doc`)).then(daDoi).catch(() => {}), [tai, id, daDoi]);
  useTaiDinhKy(tai, [tai, taiVaDoc], (x) => x.hoi_thoai_id === id, taiVaDoc);
  useEffect(() => { api.post(`/hop-thu/${id}/da-doc`).then(daDoi).catch(() => {}); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => { cuoi.current?.scrollIntoView({ block: 'end' }); }, [d?.tin?.length]);

  const kc = kenhCua(d?.kenh);
  const het = d?.het_han_tra_loi && new Date(d.het_han_tra_loi) < new Date();
  const khoa = !d?.duoc_tra_loi ? d?.ly_do_khoa : het ? `Đã quá ${kc.han} kể từ tin cuối của khách — ${kc.ten} không cho ${kc.donVi} nhắn tiếp. Chờ khách nhắn lại.` : null;

  async function gui(e) {
    e.preventDefault();
    if (!chu.trim()) return;
    setDang(true); setLoi('');
    try { await api.post(`/hop-thu/${id}/gui`, { noi_dung: chu.trim() }); setChu(''); await tai(); daDoi(); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }

  return (
    <div className="flex h-full min-h-[480px] flex-col">
      <header className="flex items-center gap-2 border-b border-slate-200 px-4 py-3">
        <button onClick={quayLai} className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 lg:hidden" aria-label="Về danh sách"><ArrowLeft className="size-5" /></button>
        {!d ? <div className="h-6 w-48 animate-pulse rounded bg-slate-100" /> : (
          <div className="min-w-0 flex-1">
            <div className="truncate font-semibold">{d.khach?.ten}{d.khach?.sdt && <span className="ml-2 text-[13px] font-normal text-slate-500">{d.khach.sdt}</span>}</div>
            <div className="flex items-center gap-1 text-xs text-slate-500"><kc.Icon className="size-3" aria-hidden />{d.trang}
              {d.het_han_tra_loi && !het && <span className="ml-2 flex items-center gap-1"><Clock className="size-3" aria-hidden />trả lời trước {gioNgayVN(d.het_han_tra_loi)}</span>}</div>
          </div>
        )}
        {d?.ban_ghi_id && <Link to={`/modules/marketing?record=${d.ban_ghi_id}`} className="nut nut-phu !h-9" aria-label="Mở thẻ lead"><ExternalLink className="size-4" aria-hidden /><span className="max-sm:sr-only">Thẻ lead</span></Link>}
      </header>
      <ol className="flex-1 space-y-2 overflow-y-auto bg-slate-50 px-4 py-3">
        {d?.tin.map((t) => (
          <li key={t.id} className={clsx('flex', t.chieu === 'ra' && 'justify-end')}>
            <div className={clsx('max-w-[80%] rounded-2xl px-3 py-2 text-[13px]', t.chieu === 'ra' ? 'rounded-br-md bg-accent-600 text-white' : 'rounded-bl-md bg-white ring-1 ring-slate-200')}>
              {t.noi_dung && <p className="whitespace-pre-wrap break-words">{t.noi_dung}</p>}
              {t.tep?.map((f, i) => (f.url
                ? <a key={i} href={f.url} target="_blank" rel="noopener noreferrer nofollow" className="mt-1 flex items-center gap-1 text-[12px] font-semibold underline"><Paperclip className="size-3.5" aria-hidden />Tệp {f.loai}</a>
                : <span key={i} className="mt-1 flex items-center gap-1 text-[12px]"><Paperclip className="size-3.5" aria-hidden />Tệp {f.loai}</span>))}
              <div className={clsx('mt-1 text-xs', t.chieu === 'ra' ? 'text-white/80' : 'text-slate-500')}>
                {t.chieu === 'ra' ? (t.nguoi_gui || d.trang) : 'Khách'} · {gioNgayVN(t.luc)}
                {t.trang_thai === 'dang_gui' && <> · <Loader2 className="inline size-3 animate-spin" aria-hidden /> đang gửi</>}
              </div>
              {t.trang_thai === 'loi' && <div className="mt-1 flex items-start gap-1 rounded bg-white/90 px-2 py-1 text-xs text-[#991b1b]"><AlertTriangle className="mt-0.5 size-3 shrink-0" aria-hidden />Chưa gửi được: {t.loi}</div>}
            </div>
          </li>
        ))}
        {d && !d.tin.length && <li className="py-10 text-center text-[13px] text-slate-500">Chưa có tin nhắn.</li>}
        <li ref={cuoi} aria-hidden />
      </ol>
      <div className="border-t border-slate-200 p-3">
        <BaoLoi>{loi}</BaoLoi>
        {khoa ? <p className="rounded bg-slate-50 px-3 py-2 text-[13px] text-slate-600">{khoa}</p> : (
          <form onSubmit={gui} className="flex items-end gap-2">
            <label className="min-w-0 flex-1"><span className="sr-only">Tin nhắn trả lời</span>
              <textarea rows={2} value={chu} onChange={(e) => setChu(e.target.value)} maxLength={2000} placeholder="Nhập tin trả lời khách…"
                onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); if (!dang) e.currentTarget.form.requestSubmit(); } }}
                className="o-nhap !h-auto resize-none py-2" /></label>
            <button disabled={dang || !chu.trim()} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Gửi</button>
          </form>
        )}
      </div>
    </div>
  );
}

export default function HopThu({ congTyId, kenh, moBanDau }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [chuaDoc, setChuaDoc] = useState(false);
  const [mo, setMo] = useState(moBanDau || null);   // mở sẵn một hội thoại (từ Danh bạ)
  useEffect(() => { if (moBanDau) setMo(moBanDau); }, [moBanDau]);
  const KI = kenhCua(kenh).Icon;
  const tai = useCallback(() => api.get('/hop-thu', { params: { cong_ty_id: congTyId, tim: tim.trim() || undefined, chua_doc: chuaDoc ? '1' : undefined, kenh } })
    .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x ?? false); setLoi(loiCua(e)); }), [congTyId, kenh, tim, chuaDoc]);  // false = chưa tải được lần nào: chỉ hiện lỗi
  useTaiDinhKy(tai, [tai]);

  return (
    <div className="the grid overflow-hidden lg:grid-cols-[340px_minmax(0,1fr)]">
      <div className={clsx('flex flex-col border-slate-200 lg:border-r', mo && 'max-lg:hidden')}>
        <div className="space-y-2 border-b border-slate-200 p-3">
          <label className="relative block">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm tên, số điện thoại" aria-label="Tìm hội thoại" className="o-nhap !h-9 pl-9 text-[13px]" />
          </label>
          <HopLoc khoa="hop-thu" tieuDe="Lọc hội thoại" rong={280} onXoa={() => setChuaDoc(false)}
            chip={chuaDoc ? [{ khoa: 'chua_doc', nhan: 'Chưa đọc', bo: () => setChuaDoc(false) }] : []}>
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={chuaDoc} onChange={(e) => setChuaDoc(e.target.checked)} className="size-4" />Chỉ hội thoại chưa đọc</label>
          </HopLoc>
        </div>
        <BaoLoi>{loi}</BaoLoi>
        {ds === null ? <div className="m-3 h-40 animate-pulse rounded-lg bg-slate-100" /> : ds === false ? null : !ds.length ? (
          <p className="px-4 py-10 text-center text-[13px] text-slate-500">{tim || chuaDoc ? 'Không có hội thoại khớp.' : `Chưa có hội thoại. Khách nhắn tới ${kenhCua(kenh).donVi} đã nối sẽ hiện ở đây.`}</p>
        ) : (
          <ul className="max-h-[640px] divide-y divide-slate-100 overflow-y-auto">
            {ds.map((h) => (
              <li key={h.id}>
                <button onClick={() => setMo(h.id)} aria-current={mo === h.id} className={clsx('flex w-full items-start gap-3 px-3 py-3 text-left hover:bg-slate-50', mo === h.id && 'bg-accent-50')}>
                  <span className="mt-0.5 flex size-9 shrink-0 items-center justify-center rounded-full bg-accent-50 text-accent-700"><KI className="size-4" aria-hidden /></span>
                  <span className="min-w-0 flex-1">
                    <span className="flex items-center gap-2"><b className={clsx('truncate', h.chua_doc ? 'font-bold' : 'font-semibold')}>{h.khach?.ten}</b>
                      {h.chua_doc && <span className="size-2 shrink-0 rounded-full bg-accent-600" aria-label="chưa đọc" />}</span>
                    <span className={clsx('block truncate text-[13px]', h.chua_doc ? 'text-navy-900' : 'text-slate-500')}>
                      {h.tin_cuoi ? <>{h.tin_cuoi.chieu === 'ra' && 'Bạn: '}{h.tin_cuoi.noi_dung || (h.tin_cuoi.co_tep ? 'Tệp / ảnh' : '')}</> : '—'}</span>
                    {h.the?.ket_thuc && <Nhan mau="xam">Đã chia / kết thúc</Nhan>}
                    {!h.the?.id && <Nhan mau="xam">Chưa có lead</Nhan>}
                  </span>
                  <span className="shrink-0 text-xs text-slate-500">{gioNgayVN(h.luc)}</span>
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>
      <div className={clsx(!mo && 'max-lg:hidden')}>
        {mo ? <KhungChat key={mo} id={mo} quayLai={() => setMo(null)} daDoi={tai} />
          : <p className="flex h-full min-h-[480px] items-center justify-center px-6 text-center text-[13px] text-slate-500">Chọn một hội thoại để đọc và trả lời khách.</p>}
      </div>
    </div>
  );
}
