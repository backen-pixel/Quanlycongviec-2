/**
 * Hộp thư mạng xã hội (033): danh sách hội thoại (tìm, lọc chưa đọc) + khung chat, trả lời khách ngay trong QLCV2.
 * Realtime (035): DB phát mã hội thoại vừa có tin qua kênh hst → sự kiện "hop-thu-doi" → tải lại ngay. Tải lại mỗi 60 giây làm dự phòng.
 * Ô trả lời khoá khi: không có quyền sửa thẻ, kết nối Trang hỏng, hoặc quá khung trả lời từ tin cuối của khách (Facebook 24 giờ, Zalo 7 ngày).
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { AlertTriangle, ArrowLeft, Clock, ExternalLink, Hourglass, Loader2, MessagesSquare, Paperclip, Phone, Search, Send, Target } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { BaoLoi, Nhan, TheSo } from '../HuyHieu';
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

const TEN_TEP = { image: 'Ảnh', gif: 'Ảnh động', sticker: 'Nhãn dán', video: 'Video', audio: 'Ghi âm', voice: 'Ghi âm', file: 'Tệp', fallback: 'Liên kết', link: 'Liên kết', location: 'Vị trí' };
const ANH = ['image', 'gif', 'sticker'];

/** Tệp khách gửi (Facebook / Zalo): ảnh, video, ghi âm hiện ngay trong khung chat; loại khác hoặc URL hết hạn → liên kết. */
function TepTin({ f }) {
  const [hong, setHong] = useState(false);   // URL của Facebook hết hạn sau một thời gian → không tải được thì về liên kết
  const ten = TEN_TEP[f.loai] || `Tệp ${f.loai}`;
  const loi = () => setHong(true);
  if (f.url && !hong) {
    if (ANH.includes(f.loai)) return (
      <a href={f.url} target="_blank" rel="noopener noreferrer nofollow" className="mt-1 block">
        <img src={f.url} alt={ten} loading="lazy" referrerPolicy="no-referrer" onError={loi} className="max-h-64 max-w-full rounded-lg object-contain" /></a>);
    if (f.loai === 'video') return <video src={f.url} controls preload="metadata" onError={loi} className="mt-1 max-h-72 max-w-full rounded-lg bg-black" />;
    if (f.loai === 'audio' || f.loai === 'voice') return <audio src={f.url} controls preload="none" onError={loi} className="mt-1 max-w-full" />;
  }
  const nhan = <><Paperclip className="size-3.5" aria-hidden />{ten}{hong && ' (không tải được — mở liên kết)'}</>;
  return f.url
    ? <a href={f.url} target="_blank" rel="noopener noreferrer nofollow" className="mt-1 flex items-center gap-1 text-[12px] font-semibold underline">{nhan}</a>
    : <span className="mt-1 flex items-center gap-1 text-[12px]">{nhan}</span>;
}

function KhungChat({ id, quayLai, daDoi, lienKet }) {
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
        <button onClick={quayLai} className="cham-rong relative rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 lg:hidden" aria-label="Về danh sách"><ArrowLeft className="size-5" /></button>
        {!d ? <div className="h-6 w-48 animate-pulse rounded bg-slate-100" /> : (
          <div className="min-w-0 flex-1">
            <div className="truncate font-semibold">{d.khach?.ten}{d.khach?.sdt && <span className="ml-2 text-[13px] font-normal text-slate-500">{d.khach.sdt}</span>}</div>
            <div className="flex items-center gap-1 text-xs text-slate-500"><kc.Icon className="size-3" aria-hidden />{d.trang}
              {d.het_han_tra_loi && !het && <span className="ml-2 flex items-center gap-1"><Clock className="size-3" aria-hidden />trả lời trước {gioNgayVN(d.het_han_tra_loi)}</span>}</div>
          </div>
        )}
        {d?.ban_ghi_id && <Link to={lienKet || `/modules/marketing?record=${d.ban_ghi_id}`} className="nut nut-phu !h-9" aria-label="Mở thẻ lead"><ExternalLink className="size-4" aria-hidden /><span className="max-sm:sr-only">Thẻ lead</span></Link>}
      </header>
      <ol className="flex-1 space-y-2 overflow-y-auto bg-slate-50 px-4 py-3">
        {d?.tin.map((t) => (
          <li key={t.id} className={clsx('flex', t.chieu === 'ra' && 'justify-end')}>
            <div className={clsx('max-w-[80%] rounded-2xl px-3 py-2 text-[13px]', t.chieu === 'ra' ? 'rounded-br-md bg-accent-600 text-white' : 'rounded-bl-md bg-white ring-1 ring-slate-200')}>
              {t.noi_dung && <p className="whitespace-pre-wrap break-words">{t.noi_dung}</p>}
              {t.tep?.map((f, i) => <TepTin key={i} f={f} />)}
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

const LEAD = { co: 'Đã có lead', chua: 'Chưa có lead' };
// Đường dẫn mở thẻ lead; thẻ đã chuyển sang module của công ty khác (CRM) → kèm công ty để trang module đổi công ty đang chọn
const duongThe = (the, congTy) => (the?.id ? `/modules/${the.module_ma || 'marketing'}?record=${the.id}${
  the.module_ma && the.module_ma !== 'marketing' && congTy?.id ? `&company=${congTy.id}` : ''}` : null);

/** Thông số hộp thư (044): ô số liệu + bảng theo Trang / công ty nhận lead (lọc qua nút Lọc hội thoại). */
function ThongSo({ ts, kenh }) {
  if (ts === false) return null;
  if (!ts) return <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">{[1, 2, 3, 4].map((i) => <div key={i} className="h-24 animate-pulse rounded-2xl bg-slate-100" />)}</div>;
  const dv = kenhCua(kenh).donVi;
  const bang = (tieuDe, ds, cot) => (
    <div className="min-w-0">
      <h4 className="mb-1 text-xs font-semibold text-slate-500">{tieuDe}</h4>
      <table className="w-full text-[13px]">
        <thead><tr className="text-left text-xs text-slate-500"><th className="py-1 font-medium">Tên</th>{cot.map(([, n]) => <th key={n} className="whitespace-nowrap py-1 pl-3 text-right font-medium">{n}</th>)}</tr></thead>
        <tbody className="divide-y divide-slate-100">{ds.map((x) => (
          <tr key={x.id || 'khong'}><td className="truncate py-1 pr-2">{x.ten}</td>{cot.map(([k, n]) => <td key={n} className="py-1 pl-3 text-right tabular-nums">{x[k]}</td>)}</tr>
        ))}</tbody>
      </table>
    </div>
  );
  return (
    <div className="space-y-3">
      <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Hội thoại" so={ts.tong} icon={MessagesSquare} tong="lam" phu={`${ts.chua_doc} chưa đọc · ${ts.hom_nay} hôm nay`} />
        <TheSo nhan="Đã có lead" so={ts.co_lead} icon={Target} tong="xanh" />
        <TheSo nhan="Chưa có lead" so={ts.chua_lead} icon={Hourglass} tong="vang" />
        <TheSo nhan="Có SĐT" so={ts.co_sdt} icon={Phone} tong="tim" phu={`${ts.co_ten} có tên`} />
      </div>
      {(ts.theo_trang?.length > 0 || ts.theo_cong_ty?.length > 0) && (
        <details className="the p-4">
          <summary className="cursor-pointer text-[13px] font-semibold text-slate-600">Theo {dv} / công ty</summary>
          <div className="mt-2 grid gap-4 md:grid-cols-2">
            {bang(dv, ts.theo_trang || [], [['tong', 'Hội thoại'], ['co_lead', 'Có lead'], ['chua_lead', 'Chưa có'], ['co_sdt', 'Có SĐT']])}
            {bang('Công ty nhận lead', ts.theo_cong_ty || [], [['tong', 'Hội thoại'], ['co_lead', 'Có lead'], ['chua_lead', 'Chưa có']])}
          </div>
        </details>
      )}
    </div>
  );
}

export default function HopThu({ congTyId, kenh, moBanDau }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [chuaDoc, setChuaDoc] = useState(false);
  const [ketNoi, setKetNoi] = useState('');      // lọc Trang / OA
  const [congTyNhan, setCongTyNhan] = useState('');   // lọc công ty nhận lead
  const [lead, setLead] = useState('');           // 'co' | 'chua'
  const [ts, setTs] = useState(null);
  const [mo, setMo] = useState(moBanDau || null);   // mở sẵn một hội thoại (từ Danh bạ)
  useEffect(() => { if (moBanDau) setMo(moBanDau); }, [moBanDau]);
  useEffect(() => { setKetNoi(''); setCongTyNhan(''); }, [congTyId, kenh]);
  const KI = kenhCua(kenh).Icon;
  const loc = { ket_noi_id: ketNoi || undefined, cong_ty_nhan_id: congTyNhan || undefined };
  const lan = useRef({ ds: 0, ts: 0 });   // chỉ nhận phản hồi của lần tải mới nhất
  const tai = useCallback(() => {
    const so = ++lan.current.ds;
    return api.get('/hop-thu', { params: { cong_ty_id: congTyId, tim: tim.trim() || undefined, chua_doc: chuaDoc ? '1' : undefined, kenh, ...loc, lead: lead || undefined } })
      .then((r) => { if (so === lan.current.ds) { setDs(r.data); setLoi(''); } })
      .catch((e) => { if (so === lan.current.ds) { setDs((x) => x ?? false); setLoi(loiCua(e)); } });   // false = chưa tải được lần nào: chỉ hiện lỗi
  }, [congTyId, kenh, tim, chuaDoc, ketNoi, congTyNhan, lead]);  // eslint-disable-line react-hooks/exhaustive-deps
  // tin realtime dồn dập (nhiều Trang / nhiều người mở) → tối đa một lần tải mỗi 1,5 giây, dùng bộ lọc mới nhất lúc tải
  const hen = useRef(null);
  const taiMoi = useRef(tai);
  taiMoi.current = tai;
  const taiGom = useCallback(() => {
    if (hen.current) return;   // đã hẹn: tin sau gộp vào lần tải đó
    hen.current = setTimeout(() => { hen.current = null; taiMoi.current(); }, 1500);
  }, []);
  useEffect(() => () => clearTimeout(hen.current), []);
  useTaiDinhKy(tai, [tai], () => true, taiGom);
  const taiTs = useCallback(() => {
    const so = ++lan.current.ts;
    return api.get('/hop-thu/thong-so', { params: { cong_ty_id: congTyId, kenh, ...loc } })
      .then((r) => { if (so === lan.current.ts) setTs(r.data); })
      .catch(() => { if (so === lan.current.ts) setTs((x) => x || false); });   // false = chưa tải được: bỏ 4 ô, không để khung chờ mãi
  }, [congTyId, kenh, ketNoi, congTyNhan]);  // eslint-disable-line react-hooks/exhaustive-deps
  useTaiDinhKy(taiTs, [taiTs], () => false);   // thông số: không tải lại theo từng tin, chỉ theo chu kỳ / đổi lọc
  const trang = (ts?.theo_trang || []).find((x) => x.id === ketNoi);
  const congTy = (ts?.theo_cong_ty || []).find((x) => x.id === congTyNhan);
  const chip = [
    chuaDoc && { khoa: 'chua_doc', nhan: 'Chưa đọc', bo: () => setChuaDoc(false) },
    ketNoi && { khoa: 'trang', nhan: trang?.ten || kenhCua(kenh).donVi, bo: () => setKetNoi('') },
    congTyNhan && { khoa: 'cong_ty', nhan: congTy?.ten || 'Công ty', bo: () => setCongTyNhan('') },
    lead && { khoa: 'lead', nhan: LEAD[lead], bo: () => setLead('') },
  ].filter(Boolean);
  const dangLoc = Boolean(tim || chuaDoc || ketNoi || congTyNhan || lead);

  return (
    <div className="space-y-4">
    <ThongSo ts={ts} kenh={kenh} />
    <div className="the grid overflow-hidden lg:grid-cols-[340px_minmax(0,1fr)]">
      <div className={clsx('flex flex-col border-slate-200 lg:border-r', mo && 'max-lg:hidden')}>
        <div className="space-y-2 border-b border-slate-200 p-3">
          <label className="relative block">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm tên, số điện thoại" aria-label="Tìm hội thoại" className="o-nhap !h-9 pl-9 text-[13px]" />
          </label>
          <HopLoc khoa="hop-thu" tieuDe="Lọc hội thoại" rong={300} chip={chip}
            onXoa={() => { setChuaDoc(false); setKetNoi(''); setCongTyNhan(''); setLead(''); }}>
            <div className="space-y-3 text-[13px]">
              <label className="block"><span className="nhan-truong">{kenhCua(kenh).donVi}</span>
                <select value={ketNoi} onChange={(e) => setKetNoi(e.target.value)} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>
                  {(ts?.theo_trang || []).map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Công ty nhận lead</span>
                <select value={congTyNhan} onChange={(e) => setCongTyNhan(e.target.value)} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>
                  {(ts?.theo_cong_ty || []).filter((x) => x.id).map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Lead</span>
                <select value={lead} onChange={(e) => setLead(e.target.value)} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>
                  {Object.entries(LEAD).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></label>
              <label className="flex items-center gap-2"><input type="checkbox" checked={chuaDoc} onChange={(e) => setChuaDoc(e.target.checked)} className="size-4" />Chỉ hội thoại chưa đọc</label>
            </div>
          </HopLoc>
        </div>
        <BaoLoi thuLai={() => { tai(); taiTs(); }}>{loi}</BaoLoi>
        {ds === null ? <div className="m-3 h-40 animate-pulse rounded-lg bg-slate-100" /> : ds === false ? null : !ds.length ? (
          <p className="px-4 py-10 text-center text-[13px] text-slate-500">{dangLoc ? 'Không có hội thoại khớp.' : `Chưa có hội thoại. Khách nhắn tới ${kenhCua(kenh).donVi} đã nối sẽ hiện ở đây.`}</p>
        ) : (
          <ul className="max-h-[640px] divide-y divide-slate-100 overflow-y-auto">
            {ds.map((h) => (
              <li key={h.id} className={clsx(mo === h.id && 'bg-accent-50')}>
                <button onClick={() => setMo(h.id)} aria-current={mo === h.id} className="flex w-full items-start gap-3 px-3 pb-1 pt-3 text-left hover:bg-slate-50">
                  <span className="mt-0.5 flex size-9 shrink-0 items-center justify-center rounded-full bg-accent-50 text-accent-700"><KI className="size-4" aria-hidden /></span>
                  <span className="min-w-0 flex-1">
                    <span className="flex items-center gap-2"><b className={clsx('truncate', h.chua_doc ? 'font-bold' : 'font-semibold')}>{h.khach?.ten}</b>
                      {h.khach?.sdt && <span className="shrink-0 text-xs tabular-nums text-slate-600">{h.khach.sdt}</span>}
                      {h.chua_doc && <span className="size-2 shrink-0 rounded-full bg-accent-600" aria-label="chưa đọc" />}</span>
                    <span className={clsx('block truncate text-[13px]', h.chua_doc ? 'text-navy-900' : 'text-slate-500')}>
                      {h.tin_cuoi ? <>{h.tin_cuoi.chieu === 'ra' && 'Bạn: '}{h.tin_cuoi.noi_dung || (h.tin_cuoi.co_tep ? 'Tệp / ảnh' : '')}</> : '—'}</span>
                  </span>
                  <span className="shrink-0 text-xs text-slate-500">{gioNgayVN(h.luc)}</span>
                </button>
                {/* lead: đường dẫn mở thẻ (ngoài nút — không lồng link trong nút) */}
                <div className="flex flex-wrap items-center gap-2 pb-3 pl-[60px] pr-3 text-xs">
                  {h.the?.id ? (
                    <Link to={duongThe(h.the, h.cong_ty)} className="cham-rong relative inline-flex min-w-0 items-center gap-1 font-semibold text-accent-700 hover:underline">
                      <ExternalLink className="size-3 shrink-0" aria-hidden /><span className="truncate">Lead #{h.the.so}{h.cong_ty?.ten ? ` · ${h.cong_ty.ten}` : ''}</span></Link>
                  ) : <Nhan mau="xam">Chưa có lead</Nhan>}
                  {h.the?.ket_thuc && <Nhan mau="xam">Đã chia / kết thúc</Nhan>}
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>
      <div className={clsx(!mo && 'max-lg:hidden')}>
        {mo ? <KhungChat key={mo} id={mo} quayLai={() => setMo(null)} daDoi={tai} lienKet={(() => { const x = (ds || []).find((y) => y.id === mo); return x && duongThe(x.the, x.cong_ty); })()} />
          : <p className="flex h-full min-h-[480px] items-center justify-center px-6 text-center text-[13px] text-slate-500">Chọn một hội thoại để đọc và trả lời khách.</p>}
      </div>
    </div>
    </div>
  );
}
