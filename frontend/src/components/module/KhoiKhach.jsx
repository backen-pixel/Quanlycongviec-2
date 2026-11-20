/** Khối Khách và khối Hội thoại của thẻ (029, 030) — hiện khi module bật "doi_tac" / "hoi_thoai". */
import { useEffect, useState } from 'react';
import { ExternalLink, Facebook, Loader2, MessagesSquare, Paperclip, Send, UserRound } from 'lucide-react';
import clsx from 'clsx';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { BaoLoi, Nhan } from '../HuyHieu';
import { kenhCua } from '../mxh/kenh';

const NGUON = { facebook: 'Facebook', zalo: 'Zalo', nhap_tay: 'Nhập tay' };
const tieuDe = 'flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide text-slate-500';
// Khung trả lời của nền tảng, giờ (033: Facebook 24 giờ, Zalo 7 ngày). Hiện cho người dùng biết trước;
// chặn thật vẫn là han_tra_loi trong DB lúc gửi.
const KHUNG_GIO = { facebook: 24, zalo: 168 };
/** 5400000 → "1 giờ 30 phút"; dưới 1 phút → "dưới 1 phút". */
function lau(ms) {
  const p = Math.floor(ms / 60000);
  if (p < 1) return 'dưới 1 phút';
  if (p < 60) return `${p} phút`;
  const gio = Math.floor(p / 60);
  if (gio < 24) return `${gio} giờ`;
  return `${Math.floor(gio / 24)} ngày`;
}

/** Khách của thẻ: tên, SĐT, email, địa chỉ, ghi chú — sửa tại chỗ (lưu khi rời ô) nếu có quyền sửa thẻ. */
export function KhoiKhach({ id, duocSua, lanTai }) {
  const [k, setK] = useState(undefined); // undefined = đang tải, null = chưa gắn khách
  const [loi, setLoi] = useState('');
  const tai = () => api.get(`/ban-ghi/${id}/khach`).then((r) => setK(r.data)).catch((e) => { setK(null); setLoi(loiCua(e)); });
  useEffect(() => { setLoi(''); tai(); }, [id, lanTai]); // eslint-disable-line react-hooks/exhaustive-deps

  async function luu(truong, giaTri) {
    const v = giaTri.trim() || null;
    if (v === (k[truong] ?? null) || (truong === 'ten' && !v)) return;
    setLoi('');
    try { await api.patch(`/ban-ghi/${id}/khach`, { [truong]: v }); await tai(); } catch (e) { setLoi(loiCua(e)); }
  }

  return (
    <div className="the space-y-3 p-4">
      <h3 className={tieuDe}><UserRound className="size-3.5" aria-hidden />Khách hàng</h3>
      <BaoLoi>{loi}</BaoLoi>
      {k === undefined ? <div className="h-24 animate-pulse rounded-lg bg-slate-100" /> : !k ? (
        <p className="py-4 text-center text-[13px] text-slate-500">Thẻ này chưa gắn khách.</p>
      ) : (
        <>
          <div className="flex flex-wrap items-center gap-1.5">
            <Nhan mau="lam">{NGUON[k.nguon] || k.nguon}</Nhan>
            {k.kenh?.map((c) => <Nhan key={c.kenh} mau="xam">{NGUON[c.kenh] || c.kenh}{c.ten_hien_thi && `: ${c.ten_hien_thi}`}</Nhan>)}
          </div>
          <fieldset disabled={!duocSua} key={k.id + k.ten + k.sdt} className="grid gap-3 sm:grid-cols-2">
            {[['ten', 'Tên khách *', 'text', 200], ['sdt', 'Số điện thoại', 'tel', 30], ['email', 'Email', 'email', 200], ['dia_chi', 'Địa chỉ', 'text', 500]].map(([f, nhan, kieu, max]) => (
              <label key={f} className="block"><span className="nhan-truong">{nhan}</span>
                <input type={kieu} defaultValue={k[f] || ''} maxLength={max} onBlur={(e) => luu(f, e.target.value)} className="o-nhap disabled:bg-slate-50" /></label>
            ))}
            <label className="block sm:col-span-2"><span className="nhan-truong">Ghi chú về khách</span>
              <textarea rows={2} defaultValue={k.ghi_chu || ''} maxLength={2000} onBlur={(e) => luu('ghi_chu', e.target.value)} className="o-nhap !h-auto py-2 disabled:bg-slate-50" /></label>
          </fieldset>
        </>
      )}
    </div>
  );
}

/** Thẻ Marketing chung: chia lead cho CRM của một công ty (031). Thẻ chuyển sang "thắng", công ty nhận thấy khách + hội thoại. */
export function ChiaLead({ id, xong }) {
  const [ds, setDs] = useState(null);
  const [chon, setChon] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  // công ty sở hữu Trang mà lead đến từ đó (034) được chọn sẵn
  useEffect(() => { api.get(`/ban-ghi/${id}/cong-ty-nhan-lead`).then((r) => { setDs(r.data); setChon(r.data.find((c) => c.so_huu)?.id || ''); }).catch((e) => { setDs([]); setLoi(loiCua(e)); }); }, [id]);
  async function chuyen() {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${id}/chuyen-cong-ty`, { cong_ty_id: chon }); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <div className="the space-y-3 p-4">
      <h3 className={tieuDe}><Send className="size-3.5" aria-hidden />Chia lead cho công ty</h3>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-10 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-[13px] text-slate-500">Chưa có công ty nào thuộc khối có CRM để nhận lead.</p>
      ) : (
        <div className="flex flex-wrap gap-2">
          <label className="min-w-0 flex-1"><span className="sr-only">Công ty nhận</span>
            <select value={chon} onChange={(e) => setChon(e.target.value)} className="o-nhap">
              <option value="">— Chọn công ty nhận —</option>
              {ds.map((c) => <option key={c.id} value={c.id}>{c.ten}{c.so_huu ? ' (sở hữu Trang)' : ''}</option>)}</select></label>
          <button onClick={chuyen} disabled={!chon || dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Chuyển cho công ty</button>
        </div>
      )}
    </div>
  );
}

/** Tin nhắn với khách (cũ → mới). Chỉ đọc: trả lời từ QLCV2 làm ở bước sau (docs/11 bước 3). */
export function KhoiHoiThoai({ id, lanTai }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [chu, setChu] = useState('');
  const [dang, setDang] = useState(false);
  const [lan, setLan] = useState(0);
  useEffect(() => {
    setLoi('');
    api.get(`/ban-ghi/${id}/hoi-thoai`).then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [id, lanTai, lan]);
  // hội thoại đang gắn với thẻ này (037: lead chuyển sang CRM mang theo hội thoại) → trả lời khách ngay trên thẻ
  const htId = ds?.findLast((t) => t.cua_the)?.hoi_thoai_id;
  useEffect(() => {   // realtime (035): tin mới của hội thoại này → tải lại
    const xuLy = (e) => { if (ds?.some((t) => t.hoi_thoai_id === e.detail?.hoi_thoai_id)) setLan((x) => x + 1); };
    window.addEventListener('hop-thu-doi', xuLy);
    return () => window.removeEventListener('hop-thu-doi', xuLy);
  }, [ds]);
  async function gui(e) {
    e.preventDefault();
    if (!chu.trim()) return;
    setDang(true); setLoi('');
    try { await api.post(`/hop-thu/${htId}/gui`, { noi_dung: chu.trim() }); setChu(''); setLan((x) => x + 1); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }

  // Hội thoại đang gắn thẻ: Trang / OA khách nhắn vào, lần khách nhắn cuối, khung trả lời còn lại
  const cuaThe = ds?.filter((t) => t.cua_the) || [];
  const vaoCuoi = cuaThe.findLast((t) => t.chieu === 'vao');
  const dau = cuaThe.at(-1) || vaoCuoi;
  const conLai = vaoCuoi && KHUNG_GIO[vaoCuoi.kenh]
    ? new Date(vaoCuoi.luc).getTime() + KHUNG_GIO[vaoCuoi.kenh] * 3600e3 - Date.now() : null;
  const KenhIcon = dau ? kenhCua(dau.kenh).Icon : null;

  return (
    <div className="the p-4">
      <h3 className={clsx(tieuDe, 'mb-3')}><MessagesSquare className="size-3.5" aria-hidden />Hội thoại với khách{ds?.length > 0 && ` (${ds.length})`}</h3>
      {dau && (
        <div className="mb-3 flex flex-wrap items-center gap-x-3 gap-y-1.5 rounded-lg bg-slate-50 px-3 py-2 text-[12.5px] text-slate-600">
          <span className="flex min-w-0 items-center gap-1.5 font-semibold text-slate-700">
            {KenhIcon && <KenhIcon className="size-3.5 shrink-0 text-slate-400" aria-hidden />}
            <span className="truncate" title={`${kenhCua(dau.kenh).ten} · ${dau.trang}`}>{dau.trang}</span></span>
          {vaoCuoi && <span className="so">Khách nhắn {lau(Date.now() - new Date(vaoCuoi.luc))} trước</span>}
          {conLai != null && (conLai > 0
            ? <span className={clsx('so rounded-md px-1.5 py-0.5 font-semibold',
                conLai < 4 * 3600e3 ? 'bg-amber-50 text-amber-700' : 'bg-slate-100 text-slate-600')}
                title={`Khung trả lời ${kenhCua(vaoCuoi.kenh).han} của ${kenhCua(vaoCuoi.kenh).ten}`}>Còn {lau(conLai)} để trả lời</span>
            : <span className="rounded-md bg-rose-50 px-1.5 py-0.5 font-semibold text-rose-700"
                title={`Quá khung trả lời ${kenhCua(vaoCuoi.kenh).han} của ${kenhCua(vaoCuoi.kenh).ten}`}>Hết khung trả lời</span>)}
        </div>
      )}
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-32 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="py-6 text-center text-[13px] text-slate-500">Chưa có tin nhắn.</p>
      ) : (
        <ol className="max-h-[420px] space-y-2 overflow-y-auto pr-1">
          {ds.map((t) => (
            <li key={t.id} className={clsx('flex', t.chieu === 'ra' && 'justify-end')}>
              <div className={clsx('max-w-[85%] rounded-2xl px-3 py-2 text-[13px]', t.chieu === 'ra' ? 'rounded-br-md bg-accent-50 text-navy-900' : 'rounded-bl-md bg-slate-100')}>
                {t.noi_dung && <p className="whitespace-pre-wrap break-words">{t.noi_dung}</p>}
                {t.tep?.map((f, i) => f.url ? (
                  <a key={i} href={f.url} target="_blank" rel="noopener noreferrer nofollow" className="mt-1 flex items-center gap-1 text-[12px] font-semibold text-accent-700 hover:underline">
                    <Paperclip className="size-3.5" aria-hidden />Tệp {f.loai || ''}<ExternalLink className="size-3" aria-hidden /></a>
                ) : <span key={i} className="mt-1 flex items-center gap-1 text-[12px] text-slate-500"><Paperclip className="size-3.5" aria-hidden />Tệp {f.loai || ''}</span>)}
                <div className="mt-1 flex items-center gap-1 text-xs text-slate-500">
                  {t.kenh === 'facebook' && <Facebook className="size-3" aria-hidden />}
                  {t.chieu === 'ra' ? (t.nguoi_gui || t.trang) : 'Khách'} · {gioNgayVN(t.luc)}
                </div>
              </div>
            </li>
          ))}
        </ol>
      )}
      {htId && (
        <form onSubmit={gui} className="mt-3 flex items-end gap-2 border-t border-slate-200 pt-3">
          <label className="min-w-0 flex-1"><span className="sr-only">Tin nhắn trả lời</span>
            <textarea rows={2} value={chu} onChange={(e) => setChu(e.target.value)} maxLength={2000} placeholder="Nhập tin trả lời khách…"
              onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); if (!dang) e.currentTarget.form.requestSubmit(); } }}
              className="o-nhap !h-auto resize-none py-2" /></label>
          <button disabled={dang || !chu.trim()} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Gửi</button>
        </form>
      )}
    </div>
  );
}
