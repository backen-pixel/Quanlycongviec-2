import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { ArrowLeft, Check, Crown, Loader2, LogOut, Pin, PinOff, Search, UserMinus, UserPlus } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { chuCaiDau } from '../../lib/dinhDang';
import { xemTruoc } from '../../lib/chat';
import { ChuCai } from '../HuyHieu';

const ngayGio = (s) => new Date(s).toLocaleString('vi-VN', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' });

/** Thông tin cuộc trò chuyện: tìm tin, tin đã ghim, thành viên (nhóm: thêm / mời ra / rời / đổi tên). */
export default function ThongTinHoiThoai({ id, h, info, toiId, quayLai, cuonDen, daRoi }) {
  const [tim, setTim] = useState('');
  const [kq, setKq] = useState(null);
  const [ten, setTen] = useState(info?.ten || '');
  const [them, setThem] = useState(null);   // danh sách người có thể thêm
  const [chon, setChon] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const nhom = info?.loai === 'nhom';
  useEffect(() => setTen(info?.ten || ''), [info?.ten]);
  useEffect(() => {
    if (tim.trim().length < 2) { setKq(null); return undefined; }
    const hen = setTimeout(() => api.get(`/chat/${id}/tim`, { params: { q: tim.trim() } }).then((r) => setKq(r.data)).catch(() => setKq([])), 300);
    return () => clearTimeout(hen);
  }, [tim, id]);

  async function goi(fn) { setLoi(''); setDang(true); try { await fn(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); } }
  const moThem = () => api.get('/chat/nguoi').then((r) => setThem(r.data.filter((n) => !info.thanh_vien.some((m) => m.id === n.id)))).catch((e) => setLoi(loiCua(e)));

  return (
    <>
      <div className="flex items-center gap-2 border-b border-slate-100 px-2 py-2">
        <button onClick={quayLai} className="rounded-full p-2 hover:bg-slate-100" aria-label="Quay lại cuộc trò chuyện"><ArrowLeft className="size-5" /></button>
        <h2 className="flex-1 text-[15px] font-bold">Thông tin</h2>
        {dang && <Loader2 className="mr-2 size-4 animate-spin text-accent-600" aria-hidden />}
      </div>
      <div className="flex-1 space-y-5 overflow-y-auto p-4">
        <div className="text-center">
          <div className="text-[16px] font-bold">{h?.ten}</div>
          <div className="text-[12px] text-slate-500">{nhom ? 'Nhóm' : info?.loai === 'phong_ban' ? `Phòng ban · ${h?.phu || ''}` : 'Trò chuyện 1-1'}</div>
        </div>
        {loi && <p className="rounded bg-rose-50 px-3 py-2 text-[12.5px] text-rose-700">{loi}</p>}

        {nhom && (
          <form onSubmit={(e) => { e.preventDefault(); goi(() => api.patch(`/chat/${id}`, { ten })); }} className="flex gap-2">
            <input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={120} aria-label="Tên nhóm" className="o-nhap !h-9 text-[13px]" />
            <button disabled={!ten.trim() || ten.trim() === info?.ten} className="nut nut-phu !h-9 shrink-0">Đổi tên</button>
          </form>
        )}

        <section>
          <label className="relative block">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm tin nhắn, tên tệp…" aria-label="Tìm trong cuộc trò chuyện"
              className="h-9 w-full rounded-full bg-slate-100 pl-9 pr-3 text-[13px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
          </label>
          {kq && (
            <ul className="mt-2 space-y-1">
              {!kq.length && <li className="py-3 text-center text-[12.5px] text-slate-500">Không tìm thấy</li>}
              {kq.map((t) => (
                <li key={t.id}><button onClick={() => cuonDen(t.id, t.tao_luc)} className="w-full rounded-lg px-2 py-1.5 text-left hover:bg-slate-50">
                  <span className="block text-[11px] text-slate-500">{t.ten_nguoi_gui} · {ngayGio(t.tao_luc)}</span>
                  <span className="line-clamp-2 text-[13px]">{xemTruoc(t)}</span></button></li>))}
            </ul>
          )}
        </section>

        <section>
          <h3 className="mb-2 flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide text-slate-500"><Pin className="size-3.5" aria-hidden />Tin đã ghim ({info?.ghim.length || 0}/5)</h3>
          {!info?.ghim.length && <p className="text-[12.5px] text-slate-400">Chưa ghim tin nào. Rê chuột (hoặc bấm) vào một tin → 📌.</p>}
          <ul className="space-y-1">
            {info?.ghim.map((t) => (
              <li key={t.id} className="flex items-start gap-2 rounded-lg bg-amber-50/60 px-2.5 py-2">
                <button onClick={() => cuonDen(t.id, t.tao_luc)} className="min-w-0 flex-1 text-left">
                  <span className="block text-[11px] text-slate-500">{t.ten_nguoi_gui} · {ngayGio(t.tao_luc)}</span>
                  <span className="line-clamp-2 text-[13px]">{xemTruoc(t)}</span></button>
                <button onClick={() => goi(() => api.post(`/chat/tin/${t.id}/ghim`, { ghim: false }))} className="rounded p-1 text-slate-400 hover:text-rose-600" aria-label="Bỏ ghim"><PinOff className="size-4" /></button>
              </li>))}
          </ul>
        </section>

        <section>
          <div className="mb-2 flex items-center">
            <h3 className="flex-1 text-[12px] font-bold uppercase tracking-wide text-slate-500">Thành viên ({info?.thanh_vien.length || 0})</h3>
            {nhom && !them && <button onClick={moThem} className="flex items-center gap-1 rounded-full px-2 py-1 text-[12.5px] font-semibold text-accent-700 hover:bg-accent-50"><UserPlus className="size-4" aria-hidden />Thêm</button>}
          </div>
          {them && (
            <div className="mb-3 rounded-xl border border-slate-200 p-2">
              <ul className="max-h-48 overflow-y-auto">
                {!them.length && <li className="py-2 text-center text-[12.5px] text-slate-500">Không còn ai để thêm</li>}
                {them.map((n) => { const da = chon.includes(n.id); return (
                  <li key={n.id}><button onClick={() => setChon(da ? chon.filter((x) => x !== n.id) : [...chon, n.id])} aria-pressed={da}
                    className="flex w-full items-center gap-2 rounded-lg px-2 py-1.5 text-left text-[13px] hover:bg-slate-50">
                    <ChuCai chu={chuCaiDau(n.ho_ten)} co="ti" /><span className="flex-1">{n.ho_ten}</span>
                    <span className={clsx('flex size-4 items-center justify-center rounded-full border-2', da ? 'border-accent-600 bg-accent-600 text-white' : 'border-slate-300')}>{da && <Check className="size-3" aria-hidden />}</span>
                  </button></li>); })}
              </ul>
              <div className="mt-2 flex justify-end gap-2">
                <button onClick={() => { setThem(null); setChon([]); }} className="nut nut-phu !h-8">Huỷ</button>
                <button disabled={!chon.length || dang} onClick={async () => { if (await goi(() => api.post(`/chat/${id}/thanh-vien`, { nhan_vien: chon }))) { setThem(null); setChon([]); } }}
                  className="nut nut-chinh !h-8">Thêm {chon.length || ''}</button>
              </div>
            </div>
          )}
          <ul className="space-y-0.5">
            {info?.thanh_vien.map((m) => (
              <li key={m.id} className="flex items-center gap-2.5 rounded-lg px-1 py-1.5">
                <ChuCai chu={chuCaiDau(m.ho_ten)} co="ti" />
                <span className="min-w-0 flex-1 truncate text-[13px]">{m.ho_ten}{m.id === toiId && ' (bạn)'}</span>
                {m.vai === 'truong' && nhom && <span className="flex items-center gap-0.5 text-[11px] font-semibold text-amber-600"><Crown className="size-3.5" aria-hidden />Trưởng nhóm</span>}
                {nhom && info.toi_la_truong && m.id !== toiId && (
                  <button onClick={() => window.confirm(`Mời ${m.ho_ten} ra khỏi nhóm?`) && goi(() => api.delete(`/chat/${id}/thanh-vien/${m.id}`))}
                    className="rounded p-1 text-slate-400 hover:text-rose-600" aria-label={`Mời ${m.ho_ten} ra khỏi nhóm`}><UserMinus className="size-4" /></button>)}
              </li>))}
          </ul>
          {info?.loai === 'phong_ban' && <p className="mt-2 text-[11.5px] text-slate-500">Thành viên tự theo phòng ban: chuyển phòng là không còn trong nhóm này.</p>}
        </section>

        {nhom && (
          <button onClick={async () => { if (window.confirm('Rời khỏi nhóm này?') && await goi(() => api.delete(`/chat/${id}/thanh-vien/${toiId}`))) daRoi(); }}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-rose-50 py-2.5 text-[13px] font-semibold text-rose-600 hover:bg-rose-100"><LogOut className="size-4" aria-hidden />Rời nhóm</button>
        )}
      </div>
    </>
  );
}
