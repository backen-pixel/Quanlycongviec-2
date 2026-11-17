import { useState } from 'react';
import { Forward, Loader2, Search, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useChat, xemTruoc } from '../../lib/chat';
import { chepTep } from '../../lib/chatTep';

/** Chuyển tiếp một tin sang các cuộc trò chuyện khác (tệp được chép sang thư mục cuộc trò chuyện đích). */
export default function ChuyenTiep({ tin, dong }) {
  const { ds } = useChat();
  const [tim, setTim] = useState('');
  const [dangGui, setDangGui] = useState(null);
  const [daGui, setDaGui] = useState([]);
  const [loi, setLoi] = useState('');
  const loc = (ds || []).filter((h) => !tim.trim() || (h.ten || '').toLowerCase().includes(tim.trim().toLowerCase()));

  async function gui(h) {
    setDangGui(h.id); setLoi('');
    try {
      const tep = [];
      for (const t of tin.tep || []) tep.push(await chepTep(t, h.id));
      await api.post(`/chat/${h.id}/tin`, { noi_dung: tin.noi_dung || null, tep, chuyen_tiep: true });
      setDaGui((x) => [...x, h.id]);
    } catch (e) { setLoi(e.response ? loiCua(e) : e.message); }
    setDangGui(null);
  }
  return (
    <div className="absolute inset-0 z-20 flex flex-col bg-white md:rounded-2xl" role="dialog" aria-label="Chuyển tiếp tin nhắn">
      <div className="flex items-center gap-2 border-b border-slate-100 px-3 py-2.5">
        <Forward className="size-5 text-accent-600" aria-hidden /><h2 className="flex-1 text-[15px] font-bold">Chuyển tiếp</h2>
        <button onClick={dong} className="rounded-full p-1.5 hover:bg-slate-100" aria-label="Đóng"><X className="size-5" /></button>
      </div>
      <div className="mx-3 mt-3 rounded-xl bg-slate-50 px-3 py-2 text-[12.5px] text-slate-600"><span className="line-clamp-3">{xemTruoc(tin)}</span>
        {tin.tep?.length > 1 && <span className="text-slate-400"> (+{tin.tep.length - 1} tệp)</span>}</div>
      <label className="relative mx-3 my-2 block">
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input autoFocus type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm cuộc trò chuyện" aria-label="Tìm cuộc trò chuyện"
          className="h-9 w-full rounded-full bg-slate-100 pl-9 pr-3 text-[13px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
      </label>
      {loi && <p className="mx-3 rounded bg-rose-50 px-3 py-1.5 text-[12px] text-rose-700">{loi}</p>}
      <ul className="flex-1 overflow-y-auto px-2 pb-2">
        {loc.map((h) => (
          <li key={h.id} className="flex items-center gap-3 rounded-xl px-2 py-2">
            <span className="min-w-0 flex-1"><span className="block truncate text-[14px] font-medium">{h.ten}</span>{h.phu && <span className="text-[11.5px] text-slate-500">{h.phu}</span>}</span>
            {daGui.includes(h.id) ? <span className="text-[12.5px] font-semibold text-emerald-600">Đã gửi</span> : (
              <button disabled={!!dangGui} onClick={() => gui(h)} className="nut nut-phu !h-8 !px-3">{dangGui === h.id ? <Loader2 className="size-4 animate-spin" aria-hidden /> : 'Gửi'}</button>)}
          </li>))}
      </ul>
    </div>
  );
}
