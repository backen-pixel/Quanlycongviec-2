/** 417 (3.8): hạn chốt của khách trên deal — khách phải chốt màu cánh, mặt đá, hệ nhôm, kính, duyệt bản vẽ… trước ngày nào.
 *  Quá hạn mà chưa chốt: máy báo phụ trách deal (một lần mỗi hạn). Mốc quá hạn / chốt trễ thành gợi ý lý do khi gia hạn với bên gây trễ "Khách".
 *  Chỉ người của deal thấy (quyền do hàm SQL quyết). */
import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { CalendarCheck, Loader2, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';
import ONgay from '../../ONgay';

const tieuDe = 'flex items-center gap-1.5 text-[12px] font-semibold uppercase tracking-wide text-slate-500';
const goiYCua = (ds) => ds.filter((h) => h.qua_han || h.tre).map((h) => `Khách chốt trễ: ${h.noi_dung} (hạn ${ngayVN(h.han)})`);

/** Lý do gợi ý từ hạn chốt của khách (deal null = không tải) */
export function useGoiYKhach(deal) {
  const [goiY, setGoiY] = useState([]);
  useEffect(() => {
    let bo = false;
    if (deal) api.get(`/han/khach/${deal}`).then((r) => { if (!bo) setGoiY(goiYCua(r.data)); }).catch(() => {});
    return () => { bo = true; };
  }, [deal]);
  return goiY;
}

export default function HanChotKhach({ deal, duocSua }) {
  const [ds, setDs] = useState(null);
  const [moi, setMoi] = useState(null);   // { noi_dung, han } khi đang thêm
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = useCallback(() => api.get(`/han/khach/${deal}`).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e))), [deal]);
  useEffect(() => { setDs(null); tai(); }, [tai]);
  const lam = async (goi) => { setDang(true); setLoi(''); try { await goi(); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); } };
  if (!ds?.length && !duocSua) return null;
  return (
    <div data-huong-dan="han-chot-khach">
      <h3 className={tieuDe}><CalendarCheck className="size-3.5" aria-hidden />Hạn chốt của khách</h3>
      {ds === null ? <div className="mt-2 h-10 animate-pulse rounded bg-slate-100" /> : (
        <ul className="mt-2 space-y-1.5 text-[13px]">
          {ds.map((h) => (
            <li key={h.id} className="flex items-center gap-2">
              <input type="checkbox" checked={!!h.xong_luc} disabled={!duocSua || dang} aria-label={`Khách đã chốt: ${h.noi_dung}`}
                onChange={(e) => lam(() => api.post(`/han/khach/${deal}`, { id: h.id, xong: e.target.checked }))} />
              <span className={clsx('min-w-0 flex-1 truncate', h.xong_luc && 'text-slate-500 line-through')} title={h.noi_dung}>{h.noi_dung}</span>
              <span className={clsx('so shrink-0', h.qua_han ? 'font-semibold text-rose-600' : h.tre ? 'text-amber-700' : 'text-slate-600')}
                title={h.qua_han ? 'Quá hạn, khách chưa chốt' : h.tre ? 'Khách chốt trễ hạn' : undefined}>{ngayVN(h.han)}</span>
              {duocSua && <button type="button" onClick={() => lam(() => api.delete(`/han/khach/muc/${h.id}`))} disabled={dang}
                className="shrink-0 text-slate-400 hover:text-rose-600" aria-label={`Xoá mốc ${h.noi_dung}`}><Trash2 className="size-3.5" aria-hidden /></button>}
            </li>))}
          {!ds.length && <li className="text-slate-500">Chưa có mốc nào. Ghi ngày khách phải chốt vật liệu / duyệt bản vẽ để máy nhắc khi quá hạn.</li>}
        </ul>)}
      {duocSua && (moi ? (
        <div className="mt-2 space-y-2">
          <input value={moi.noi_dung} onChange={(e) => setMoi((x) => ({ ...x, noi_dung: e.target.value }))} maxLength={200} autoFocus
            placeholder="Vd: Chốt màu cánh, duyệt bản vẽ" className="o-nhap !h-9" aria-label="Khách cần chốt gì" />
          <div className="flex gap-2">
            <ONgay value={moi.han} onChange={(e) => setMoi((x) => ({ ...x, han: e.target.value }))} className="o-nhap !h-9 min-w-0 flex-1" aria-label="Hạn khách phải chốt" />
            <button type="button" onClick={() => setMoi(null)} className="nut nut-phu !h-9 text-xs">Thôi</button>
            <button type="button" disabled={dang || moi.noi_dung.trim().length < 2 || !moi.han} className="nut nut-chinh !h-9 text-xs"
              onClick={async () => { if (await lam(() => api.post(`/han/khach/${deal}`, { noi_dung: moi.noi_dung.trim(), han: moi.han }))) setMoi(null); }}>
              {dang && <Loader2 className="size-3.5 animate-spin" aria-hidden />}Thêm</button>
          </div>
        </div>)
        : <button type="button" onClick={() => setMoi({ noi_dung: '', han: '' })} data-huong-dan="them-han-chot-khach" className="cham-rong relative mt-2 flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline">
            <Plus className="size-3.5" aria-hidden />Thêm hạn chốt</button>)}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
