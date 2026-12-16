/**
 * Bảng lịch của hộp Kế hoạch SX & VC/LĐ (278, theo QLCV1 "Lịch sự kiện" bên phải form thiết lập kế hoạch).
 * Lịch tháng (tuần từ thứ Hai): mỗi ngày số đơn của xưởng đang chọn có ngày lắp, lượt lấy hàng + lượt lắp của đơn vị lắp — chỉ số đếm.
 * Chọn chế độ "Ngày lắp" / "Lấy hàng" rồi bấm ngày để điền vào ô tương ứng; ngày đã qua không chọn; ngày lễ / Chủ nhật tô riêng.
 */
import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import api from '../../../lib/api';
import { homNay } from '../../../lib/dinhDang';
import { DAU_TUAN, oThang, useLichCongTy } from '../../../lib/lich';
import { congNgay } from '../../../lib/lichLap';

export default function LichKeHoach({ theId, congTyId, xuong, ld, ngayLap, ngayXong, soNgayLap = 1, ngayGiao, chonLap, chonGiao, coGiao, lapTu }) {
  const goc = ngayLap || homNay();
  const [th, setTh] = useState({ nam: Number(goc.slice(0, 4)), thang: Number(goc.slice(5, 7)) });
  const [che, setChe] = useState('lap');
  const [dem, setDem] = useState({});
  const { le, napNam } = useLichCongTy(congTyId);
  const o = useMemo(() => oThang(th.nam, th.thang), [th]);
  const hom = homNay();
  // 279: lắp nhiều ngày liền — tô cả dải ngày lắp
  const cuoiLap = ngayLap && soNgayLap > 1 ? congNgay(ngayLap, soNgayLap - 1) : ngayLap;
  const trongLap = (n) => ngayLap && n >= ngayLap && n <= cuoiLap;
  useEffect(() => { napNam(th.nam); }, [th.nam, napNam]);
  useEffect(() => {
    setDem({});
    if (!xuong && !ld) return;
    api.get(`/hanh-trinh/${theId}/lich-ke-hoach`, { params: { ...(xuong && { xuong }), ...(ld && { ld }), tu: o[0].ngay, den: o.at(-1).ngay } })
      .then((r) => setDem(Object.fromEntries(r.data.map((x) => [x.ngay, x])))).catch(() => setDem({}));
  }, [theId, xuong, ld, o]);
  useEffect(() => { if (!coGiao) setChe('lap'); }, [coGiao]);
  const doiThang = (n) => setTh(({ nam, thang }) => { const t = thang + n; return t < 1 ? { nam: nam - 1, thang: 12 } : t > 12 ? { nam: nam + 1, thang: 1 } : { nam, thang: t }; });
  const nut = (k, t) => (
    <button type="button" onClick={() => setChe(k)} disabled={k === 'giao' && !coGiao} aria-pressed={che === k}
      className={clsx('h-8 rounded-lg border px-2.5 text-xs font-semibold transition disabled:opacity-40',
        che === k ? (k === 'lap' ? 'border-teal-600 bg-teal-600 text-white' : 'border-sky-600 bg-sky-600 text-white') : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>{t}</button>);

  return (
    <div className="rounded-xl border border-slate-200 bg-slate-50/60 p-4" data-huong-dan="lich-ke-hoach">
      <div className="flex items-center gap-1">
        <button type="button" onClick={() => doiThang(-1)} className="rounded p-1.5 text-slate-500 hover:bg-white" aria-label="Tháng trước"><ChevronLeft className="size-4" aria-hidden /></button>
        <span className="so flex-1 text-center text-[15px] font-semibold">Tháng {th.thang}/{th.nam}</span>
        <button type="button" onClick={() => doiThang(1)} className="rounded p-1.5 text-slate-500 hover:bg-white" aria-label="Tháng sau"><ChevronRight className="size-4" aria-hidden /></button>
      </div>
      <div className="mt-2 flex items-center gap-1.5" role="group" aria-label="Bấm ngày để điền">
        <span className="text-xs text-slate-500">Chọn:</span>{nut('lap', 'Ngày lắp')}{nut('giao', 'Lấy hàng')}
      </div>
      <div className="mt-3 grid grid-cols-7 gap-1.5 text-center">
        {DAU_TUAN.map((t) => <span key={t} className="text-[11px] font-semibold uppercase text-slate-400">{t}</span>)}
        {o.map((x) => {
          const n = dem[x.ngay]; const qua = x.ngay < hom || (che === 'lap' && lapTu && x.ngay < lapTu); const nghi = x.thu === 0 || le[x.ngay];
          return (
            <button key={x.ngay} type="button" disabled={qua} title={[le[x.ngay], n?.lap && `${n.lap} đơn xưởng lắp`, n?.giao && `${n.giao} lượt lấy hàng`, n?.lap_ld && `${n.lap_ld} lượt lắp của đội`].filter(Boolean).join(' · ') || undefined}
              onClick={() => (che === 'giao' ? chonGiao(x.ngay) : chonLap(x.ngay))}
              className={clsx('flex min-h-20 flex-col items-stretch gap-0.5 rounded-lg border p-1 text-left transition disabled:cursor-default',
                !x.trongThang && 'opacity-40', qua ? 'border-transparent bg-transparent text-slate-300' : nghi ? 'border-rose-100 bg-rose-50/60 hover:border-slate-300' : 'border-slate-200 bg-white hover:border-accent-600/60',
                trongLap(x.ngay) && 'ring-2 ring-teal-600', trongLap(x.ngay) && x.ngay !== ngayLap && 'bg-teal-50', x.ngay === ngayGiao && 'ring-2 ring-sky-600', x.ngay === ngayXong && 'ring-2 ring-indigo-500', x.ngay === hom && 'font-bold')}>
              <span className={clsx('so px-0.5 text-sm', nghi && !qua && 'text-rose-600')}>{x.so}</span>
              {n?.lap > 0 && <span className="so truncate rounded bg-indigo-100 px-1 text-[11px] text-indigo-800">Lắp {n.lap}</span>}
              {n?.giao > 0 && <span className="so truncate rounded bg-sky-100 px-1 text-[11px] text-sky-800">Giao {n.giao}</span>}
              {n?.lap_ld > 0 && <span className="so truncate rounded bg-teal-100 px-1 text-[11px] text-teal-800">Đội {n.lap_ld}</span>}
              {/* mốc của deal này — chữ đặc, dễ thấy */}
              {[[ngayXong, 'Hoàn thiện', 'bg-indigo-600'], [ngayGiao, 'Lấy hàng', 'bg-sky-600'], [ngayLap, 'Lắp', 'bg-teal-600']].map(([d, t, mau]) => d === x.ngay &&
                <span key={t} className={clsx('mt-auto truncate rounded px-1 text-center text-[10px] font-bold uppercase text-white', mau)}>{t}</span>)}
            </button>);
        })}
      </div>
      <p className="mt-2 text-[11px] leading-snug text-slate-500">
        <span className="rounded bg-indigo-100 px-1 text-indigo-800">Lắp</span> đơn xưởng ·
        <span className="ml-1 rounded bg-sky-100 px-1 text-sky-800">Giao</span> lấy hàng ·
        <span className="ml-1 rounded bg-teal-100 px-1 text-teal-800">Đội</span> đội lắp</p>
    </div>
  );
}
