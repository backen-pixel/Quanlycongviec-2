import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { ArrowLeft, Bell, Check, Loader2, MessageCircle, PenSquare, Search, Sparkles, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useChat } from '../../lib/chat';
import { chuCaiDau, gioCuaLuc, ngayCuaLuc } from '../../lib/dinhDang';
import { ChuCai } from '../HuyHieu';
import CuocTroChuyen, { AnhDaiDien } from './CuocTroChuyen';
import TroLyAI from './TroLyAI';

const gio = gioCuaLuc;
function thoiGianNgan(s) {
  if (!s) return '';
  const d = new Date(s); const phut = (Date.now() - d) / 60000;
  if (phut < 1) return 'vừa xong';
  if (phut < 60) return `${Math.floor(phut)} phút`;
  if (d.toDateString() === new Date().toDateString()) return gio(s);
  return ngayCuaLuc(d);
}

function DanhSach({ moHoiThoai, moTaoMoi, moTroLy }) {
  const { ds, online, setMo } = useChat();
  const [tim, setTim] = useState('');
  const [quyenTb, setQuyenTb] = useState(() => ('Notification' in window ? Notification.permission : 'denied'));
  const loc = (ds || []).filter((h) => !tim.trim() || (h.ten || '').toLowerCase().includes(tim.trim().toLowerCase()));
  return (
    <>
      <div className="flex items-center gap-2 border-b border-slate-100 px-4 py-3 max-md:pl-2">
        <button onClick={() => setMo(false)} className="rounded-full p-2 text-slate-500 hover:bg-slate-100 md:hidden" aria-label="Đóng tin nhắn"><X className="size-5" /></button>
        <h2 className="flex-1 text-[16px] font-bold">Tin nhắn</h2>
        {quyenTb === 'default' && <button onClick={() => Notification.requestPermission().then(setQuyenTb)} className="flex items-center gap-1 rounded-full bg-amber-50 px-2.5 py-1.5 text-[11.5px] font-semibold text-amber-700 hover:bg-amber-100" title="Báo tin mới khi bạn ở tab khác"><Bell className="size-3.5" aria-hidden />Bật thông báo</button>}
        <button onClick={moTaoMoi} className="cham-rong relative rounded-full p-2 text-accent-700 hover:bg-accent-50" aria-label="Tin nhắn mới"><PenSquare className="size-5" /></button>
      </div>
      <label className="relative mx-4 my-2 block">
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm cuộc trò chuyện" aria-label="Tìm cuộc trò chuyện"
          className="h-9 w-full rounded-full bg-slate-100 pl-9 pr-3 text-[13px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
      </label>
      <button onClick={moTroLy} className="mx-2 mb-1 flex items-center gap-3 rounded-xl bg-gradient-to-r from-accent-50 to-violet-50 px-3 py-2.5 text-left hover:from-accent-100 hover:to-violet-100">
        <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-accent-600 to-cham-500 text-white"><Sparkles className="size-5" aria-hidden /></span>
        <span className="min-w-0"><span className="block text-[13.5px] font-semibold">Trợ lý AI</span>
          </span>
      </button>
      <ul className="flex-1 overflow-y-auto px-2 pb-2">
        {!ds &&<li className="p-6 text-center"><Loader2 className="mx-auto size-5 animate-spin text-slate-400" aria-hidden /></li>}
        {ds && !loc.length && <li className="p-8 text-center text-[13px] text-slate-500">{tim ? 'Không tìm thấy' : 'Chưa có cuộc trò chuyện. Bấm ✎ để nhắn cho đồng nghiệp.'}</li>}
        {loc.map((h) => {
          const chua = h.chua_doc > 0;
          return (
            <li key={h.id}>
              <button onClick={() => moHoiThoai(h.id)} className="flex w-full items-center gap-3 rounded-xl px-2 py-2.5 text-left hover:bg-slate-50">
                <AnhDaiDien h={h} online={h.loai === 'truc_tiep' && online.has(h.doi_phuong_id)} />
                <span className="min-w-0 flex-1">
                  <span className="flex items-baseline gap-2"><span className={clsx('min-w-0 flex-1 truncate text-[14px]', chua ? 'font-bold' : 'font-medium')}>{h.ten}</span>
                    <span className={clsx('shrink-0 text-[11px]', chua ? 'font-semibold text-accent-700' : 'text-slate-400')}>{thoiGianNgan(h.tin_cuoi_luc)}</span></span>
                  <span className="flex items-center gap-2"><span className={clsx('min-w-0 flex-1 truncate text-[12.5px]', chua ? 'font-semibold text-slate-800' : 'text-slate-500')}>
                    {h.tin_cuoi ? `${h.tin_cuoi_cua_toi ? 'Bạn: ' : ''}${h.tin_cuoi}` : h.phu || 'Chưa có tin nhắn'}</span>
                    {chua && <span className="so min-w-5 rounded-full bg-rose-500 px-1.5 text-center text-[11px] font-bold text-white">{h.chua_doc >= 100 ? '99+' : h.chua_doc}</span>}</span>
                </span>
              </button>
            </li>
          );
        })}
      </ul>
    </>
  );
}

function TaoMoi({ quayLai, moHoiThoai }) {
  const { taiDs, moVoi, toiId } = useChat();
  const [nguoi, setNguoi] = useState(null);
  const [tim, setTim] = useState('');
  const [nhom, setNhom] = useState(false);
  const [chon, setChon] = useState([]);
  const [ten, setTen] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get('/chat/nguoi').then((r) => setNguoi(r.data.filter((n) => n.id !== toiId))).catch((e) => setLoi(loiCua(e))); }, [toiId]);
  const loc = (nguoi || []).filter((n) => !tim.trim() || `${n.ho_ten} ${n.ma_nv || ''}`.toLowerCase().includes(tim.trim().toLowerCase()));
  async function taoNhom() {
    setDang(true); setLoi('');
    try { const { data } = await api.post('/chat/nhom', { ten, thanh_vien: chon }); await taiDs(); moHoiThoai(data.id); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  return (
    <>
      <div className="flex items-center gap-2 border-b border-slate-100 px-2 py-2">
        <button onClick={quayLai} className="rounded-full p-2 hover:bg-slate-100" aria-label="Quay lại"><ArrowLeft className="size-5" /></button>
        <h2 className="flex-1 text-[15px] font-bold">{nhom ? 'Tạo nhóm' : 'Tin nhắn mới'}</h2>
        <button onClick={() => { setNhom(!nhom); setChon([]); }} className="rounded-full px-3 py-1.5 text-[12.5px] font-semibold text-accent-700 hover:bg-accent-50">{nhom ? 'Nhắn 1-1' : 'Tạo nhóm'}</button>
      </div>
      {nhom && (
        <div className="space-y-2 border-b border-slate-100 p-3">
          <input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={120} placeholder="Tên nhóm (vd: Dự án Vinhomes)" aria-label="Tên nhóm" className="o-nhap !h-9 text-[13px]" />
          <button disabled={!ten.trim() || !chon.length || dang} onClick={taoNhom} className="nut nut-chinh w-full !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Tạo nhóm ({chon.length} người)</button>
        </div>
      )}
      <label className="relative mx-3 my-2 block">
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input autoFocus type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm đồng nghiệp" aria-label="Tìm đồng nghiệp"
          className="h-9 w-full rounded-full bg-slate-100 pl-9 pr-3 text-[13px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
      </label>
      {loi && <p className="mx-3 rounded bg-rose-50 px-3 py-2 text-[12.5px] text-rose-700">{loi}</p>}
      <ul className="flex-1 overflow-y-auto px-2 pb-2">
        {!nguoi && !loi && <li className="p-6 text-center"><Loader2 className="mx-auto size-5 animate-spin text-slate-400" aria-hidden /></li>}
        {loc.map((n) => {
          const da = chon.includes(n.id);
          return (
            <li key={n.id}>
              <button onClick={async () => {
                if (nhom) { setChon(da ? chon.filter((x) => x !== n.id) : [...chon, n.id]); return; }
                try { await moVoi(n.id); quayLai('hoi_thoai'); } catch (e) { setLoi(loiCua(e)); }
              }} className="flex w-full items-center gap-3 rounded-xl px-2 py-2 text-left hover:bg-slate-50" aria-pressed={nhom ? da : undefined}>
                <ChuCai chu={chuCaiDau(n.ho_ten)} />
                <span className="min-w-0 flex-1"><span className="block truncate text-[14px] font-medium">{n.ho_ten}</span><span className="text-[11.5px] text-slate-500">{n.ma_nv}</span></span>
                {nhom && <span className={clsx('flex size-5 items-center justify-center rounded-full border-2', da ? 'border-accent-600 bg-accent-600 text-white' : 'border-slate-300')}>{da && <Check className="size-3" aria-hidden />}</span>}
              </button>
            </li>
          );
        })}
      </ul>
    </>
  );
}

/** Bong bóng chat nổi góc phải dưới + cửa sổ chat (điện thoại: toàn màn hình). */
export default function BongBongChat() {
  const { mo, setMo, dangXem, setDangXem, tongChuaDoc, ds } = useChat();
  const [man, setMan] = useState('ds');   // ds | tao | hoi_thoai
  useEffect(() => { if (mo && dangXem) setMan('hoi_thoai'); }, [mo, dangXem]);
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (e.key === 'Escape') setMo(false); };
    window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f);
  }, [mo, setMo]);
  const moHoiThoai = useCallback((id) => { setDangXem(id); setMan('hoi_thoai'); }, [setDangXem]);
  const veDs = () => { setDangXem(null); setMan('ds'); };

  return (
    <div className="print:hidden">
      {mo && (
        <div role="dialog" aria-label="Tin nhắn"
          // máy tính md:z-40: hộp thoại (z-50) mở sau phải nằm TRÊN cửa sổ chat, không bị chat che
          className="noi-len fixed inset-0 z-50 flex flex-col bg-white md:z-40 md:inset-auto md:bottom-24 md:right-6 md:h-[min(620px,calc(100vh-8rem))] md:w-[380px] md:rounded-2xl md:border md:border-slate-200 md:shadow-2xl">
          <div className="flex min-h-0 flex-1 flex-col pb-[env(safe-area-inset-bottom)] md:overflow-hidden md:rounded-2xl">
            {man === 'ds' && <DanhSach moHoiThoai={moHoiThoai} moTaoMoi={() => setMan('tao')} moTroLy={() => setMan('ai')} />}
            {man === 'ai' && <TroLyAI quayLai={() => setMan('ds')} dong={() => setMo(false)} />}
            {man === 'tao' && <TaoMoi quayLai={(den) => setMan(den === 'hoi_thoai' ? 'hoi_thoai' : 'ds')} moHoiThoai={moHoiThoai} />}
            {man === 'hoi_thoai' && dangXem && <CuocTroChuyen id={dangXem} quayLai={veDs} />}
          </div>
        </div>
      )}
      <button onClick={() => setMo(!mo)} aria-expanded={mo} aria-label={tongChuaDoc ? `Tin nhắn, ${tongChuaDoc} cuộc trò chuyện chưa đọc` : 'Tin nhắn'}
        // G19: điện thoại — nút nhỏ hơn (44 px) sát mép phải, bớt che nút ở chân thẻ; trang có đệm đáy (AppLayout) để cuộn nội dung lên khỏi nút
        // điện thoại z-30: nằm dưới hộp thoại / bộ lọc / ngăn thẻ (z-40), không che nút Xong, Tạo
        className={clsx('fixed bottom-[4.5rem] right-2 z-30 flex size-11 items-center justify-center rounded-full bg-gradient-to-br from-accent-600 to-cham-500 text-white shadow-[0_10px_25px_-8px_rgba(79,70,229,.8)] transition hover:scale-105 md:bottom-6 md:right-6 md:z-40 md:size-14',
          mo && 'max-md:hidden')}>
        {mo ? <X className="size-6" aria-hidden /> : <MessageCircle className="size-6" aria-hidden />}
        {!mo && tongChuaDoc > 0 && <span key={tongChuaDoc} className="nay so absolute -right-0.5 -top-0.5 min-w-5 rounded-full border-2 border-white bg-rose-500 px-1 text-center text-[11px] font-bold">{tongChuaDoc > 99 ? '99+' : tongChuaDoc}</span>}
        {!ds && <span className="sr-only">Đang tải</span>}
      </button>
    </div>
  );
}
