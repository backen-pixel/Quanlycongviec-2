/**
 * Bảng lịch của hộp Kế hoạch SX & VC/LĐ (278, theo QLCV1 "Lịch sự kiện" bên phải form thiết lập kế hoạch).
 * Lịch tháng (tuần từ thứ Hai): mỗi ngày số đơn của xưởng đang chọn có ngày lắp, lượt lấy hàng + lượt lắp của đơn vị lắp — chỉ số đếm.
 * Chọn chế độ "Ngày lắp" / "Lấy hàng" rồi bấm ngày để điền vào ô tương ứng; ngày đã qua không chọn; ngày lễ / Chủ nhật tô riêng.
 * 601 (docs/36 P4): ngày vừa bấm có số đơn thì liệt kê dưới lịch — đơn của mình có tên, đơn khác chỉ là số (don_ngay_ke_hoach).
 */
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import api from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { DAU_TUAN, oThang, useLichCongTy } from '../../../lib/lich';
import { congNgay } from '../../../lib/lichLap';

const LOAI = { lap: ['Lắp', 'bg-indigo-100 text-indigo-800'], giao: ['Giao', 'bg-sky-100 text-sky-800'], lap_ld: ['Đội', 'bg-teal-100 text-teal-800'] };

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
  // 601: ngày vừa bấm → danh sách đơn của ngày đó (chỉ tải khi ngày có số đếm)
  const [xem, setXem] = useState(null);   // { ngay, don[], khac } | { ngay, loi }
  useEffect(() => { setXem(null); }, [xuong, ld]);
  const xemNgay = (ngay) => {
    if (!dem[ngay]) { setXem(null); return; }
    setXem({ ngay, dang: true });
    api.get(`/hanh-trinh/${theId}/lich-ke-hoach/ngay`, { params: { ...(xuong && { xuong }), ...(ld && { ld }), ngay } })
      .then((r) => setXem({ ngay, ...r.data })).catch(() => setXem({ ngay, loi: true }));
  };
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
              onClick={() => { (che === 'giao' ? chonGiao : chonLap)(x.ngay); xemNgay(x.ngay); }}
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
      {xem && (
        <div className="mt-3 rounded-lg border border-slate-200 bg-white p-3 text-[13px]" aria-live="polite" data-huong-dan="don-ngay-ke-hoach">
          <p className="font-semibold">Cùng ngày {ngayVN(xem.ngay)}</p>
          {xem.dang ? <p className="mt-1 text-slate-500">Đang tải…</p> : xem.loi ? <p className="mt-1 text-red-700">Chưa tải được danh sách đơn.</p> : (<>
            <ul className="mt-1 space-y-1">
              {xem.don.map((d, i) => (
                <li key={i} className="flex flex-wrap items-baseline gap-x-2">
                  <span className={clsx('so shrink-0 rounded px-1 text-[11px]', LOAI[d.loai][1])}>{LOAI[d.loai][0]}</span>
                  {d.cua_deal_nay ? <span className="min-w-0 truncate font-medium">#{d.deal_so} {d.deal} <span className="text-slate-500">(đơn này)</span></span>
                    : <Link to={`/projects/${d.deal_id}`} target="_blank" className="min-w-0 truncate font-medium text-accent-700 hover:underline">#{d.deal_so} {d.deal}</Link>}
                  <span className="text-xs text-slate-500">{d.phan} #{d.the_so}</span>
                </li>))}
            </ul>
            {xem.khac > 0 && <p className="mt-1 text-xs text-slate-500">+ {xem.khac} đơn khác bạn không xem được (của người khác)</p>}
          </>)}
        </div>)}
      <p className="mt-2 text-[11px] leading-snug text-slate-500">
        <span className="rounded bg-indigo-100 px-1 text-indigo-800">Lắp</span> đơn xưởng ·
        <span className="ml-1 rounded bg-sky-100 px-1 text-sky-800">Giao</span> lấy hàng ·
        <span className="ml-1 rounded bg-teal-100 px-1 text-teal-800">Đội</span> đội lắp</p>
    </div>
  );
}
