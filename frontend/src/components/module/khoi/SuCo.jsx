/**
 * Sự cố công trình trên thẻ Lắp đặt (471) — dùng trong khối Phát sinh (KhoiHanhTrinh).
 * Chọn mức khi ghi (quyết định ai được báo); sự cố không xoá, chỉ "Đóng sự cố" kèm cách xử lý (giữ nội dung). Logic: lib/lapDat.js.
 */
import { useCallback, useEffect, useState } from 'react';
import { CheckCircle2, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN } from '../../../lib/dinhDang';
import { MUC_SU_CO, tenMucSuCo } from '../../../lib/lapDat';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';

/** Trạng thái sự cố của thẻ: { [id phát sinh]: { muc, dong_luc, dong_boi, cach_xu_ly } }. bat = false thì không tải (thẻ không phải Lắp đặt). */
export function useSuCo(theId, bat) {
  const [ds, setDs] = useState({});
  const tai = useCallback(() => {
    if (!bat) return Promise.resolve();
    return api.get(`/hanh-trinh/${theId}/su-co`).then((r) => setDs(Object.fromEntries(r.data.map((x) => [x.id, x])))).catch(() => setDs({}));
  }, [theId, bat]);
  useEffect(() => { tai(); }, [tai]);
  return [ds, tai];
}

export function ChonMucSuCo({ muc, doi }) {
  return (
    <fieldset className="sm:col-span-2" data-huong-dan="bao-su-co">
      <legend className="nhan-truong">Mức sự cố *</legend>
      <div className="flex flex-col gap-1 text-[13px]">
        {MUC_SU_CO.map(([ma, ten, bao]) => (
          <label key={ma} className="flex min-h-11 items-center gap-2"><input type="radio" name="muc-su-co" required checked={muc === ma} onChange={() => doi(ma)} className="size-4" />
            <span><b className="font-semibold">{ten}</b> <span className="text-slate-500">— {bao}</span></span></label>))}
      </div>
    </fieldset>
  );
}

export function NhanSuCo({ x }) {
  return <>
    <Nhan mau={x.muc === 'tai_cho' ? 'xam' : 'do'}>{tenMucSuCo(x.muc)}</Nhan>
    {x.dong_luc ? <Nhan mau="xanh"><CheckCircle2 className="size-3" aria-hidden />Đã đóng</Nhan> : <Nhan mau="vang">Đang mở</Nhan>}
  </>;
}

export function CachXuLy({ x }) {
  if (!x.dong_luc) return null;
  return <p className="mt-0.5 text-slate-600"><span className="font-semibold">Cách xử lý:</span> {x.cach_xu_ly}
    <span className="text-xs text-slate-500"> · {x.dong_boi || '—'} · <span className="so">{gioNgayVN(x.dong_luc)}</span></span></p>;
}

export function HopDongSuCo({ ps, dong, xong }) {
  const [cach, setCach] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const gui = async () => {
    setDang(true); setLoi('');
    try { await api.post(`/hanh-trinh/phat-sinh/${ps.id}/dong`, { cach_xu_ly: cach.trim() }); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  return (
    <HopThoai tieuDe="Đóng sự cố" moTa={ps.ghi_chu || ps.loai} dong={dong}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="button" onClick={gui} disabled={dang || cach.trim().length < 3} className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Đóng sự cố</button></>}>
      <label className="block text-[13px] font-medium">Cách xử lý *
        <textarea value={cach} onChange={(e) => setCach(e.target.value)} maxLength={1000} rows={3} className="o-nhap mt-1 !h-auto py-2"
          placeholder="Xưởng giao bù chiều nay, đã lắp đủ…" /></label>
      <p className="mt-2 text-xs text-slate-500">Sự cố không xoá được; đóng thì giữ nội dung, người đã được báo nhận tin đã xử lý.</p>
      <div className="mt-2"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}
