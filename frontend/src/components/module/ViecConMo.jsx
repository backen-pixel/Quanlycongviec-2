/**
 * Dải "còn việc chưa xong" (297, docs/25 C3): thẻ đã kết thúc mà còn việc mở (QLCV1: 19 việc mở lúc Hoàn thành) — nhắc, và cho
 * người có quyền sửa chọn việc để đóng kèm lý do. Không tự đóng.
 */
import { useEffect, useState } from 'react';
import { CheckCheck, ListChecks, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';

export default function ViecConMo({ id, duocSua, lanTai, xong }) {
  const [ds, setDs] = useState([]);
  const [mo, setMo] = useState(false);
  const [chon, setChon] = useState(new Set());
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    let bo = false;
    api.get(`/ban-ghi/${id}/viec`).then((r) => { if (!bo) setDs((r.data || []).filter((v) => !v.xong)); }).catch(() => { if (!bo) setDs([]); });
    return () => { bo = true; };
  }, [id, lanTai]);
  if (!ds.length) return null;
  const doi = (k) => setChon((s) => { const x = new Set(s); if (x.has(k)) x.delete(k); else x.add(k); return x; });
  async function dong() {
    setDang(true); setLoi('');
    try {
      await api.post(`/ban-ghi/${id}/dong-viec-con-mo`, { ids: [...chon], ly_do: ly.trim() });
      setMo(false); setLy(''); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mb-3 flex flex-wrap items-center gap-2 rounded-lg border border-amber-200 bg-amber-50 px-3 py-2 text-[13px] text-amber-900">
      <ListChecks className="size-4 shrink-0" aria-hidden />
      <span className="flex-1">Thẻ đã kết thúc, còn <b>{ds.length}</b> việc chưa xong.</span>
      {duocSua && <button type="button" onClick={() => { setChon(new Set(ds.map((v) => v.id))); setLoi(''); setMo(true); }} className="nut nut-phu !h-8 text-xs">
        <CheckCheck className="size-3.5" aria-hidden />Đóng việc còn mở</button>}
      {mo && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setMo(false); } }}>
          <HopThoai tieuDe="Đóng việc còn mở" moTa="Việc được đánh dấu xong, kết quả ghi lý do bạn nhập." dong={() => setMo(false)}
            chan={<><button type="button" onClick={() => setMo(false)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={dong} disabled={dang || !chon.size || ly.trim().length < 3} className="nut nut-chinh">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCheck className="size-4" aria-hidden />}Đóng {chon.size} việc</button></>}>
            <ul className="max-h-64 space-y-1 overflow-y-auto rounded-lg border border-slate-200 p-2">
              {ds.map((v) => (
                <li key={v.id}><label className="flex items-start gap-2 text-[13px]">
                  <input type="checkbox" checked={chon.has(v.id)} onChange={() => doi(v.id)} className="mt-0.5 size-4" />
                  <span className="min-w-0 flex-1">{v.tieu_de}{v.nguoi_lam && <span className="text-xs text-slate-500"> · {v.nguoi_lam}</span>}</span></label></li>))}
            </ul>
            <label className="mt-3 block"><span className="nhan-truong">Lý do *</span>
              <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Vd: đơn đã hoàn thành, việc không còn cần" className="o-nhap" /></label>
            <BaoLoi>{loi}</BaoLoi>
          </HopThoai>
        </div>)}
    </div>
  );
}
