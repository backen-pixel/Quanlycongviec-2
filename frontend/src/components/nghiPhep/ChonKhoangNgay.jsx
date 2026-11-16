import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import { DAU_TUAN, ngayCua, oThang } from '../../lib/lich';
import { THU } from '../../lib/thue';

const nhanNgay = (s) => { const d = ngayCua(s); return `${THU[d.getDay()]} ${s.slice(8)}/${s.slice(5, 7)}/${s.slice(0, 4)}`; };

/**
 * Lịch nhỏ chọn khoảng nghỉ: bấm ngày đầu rồi ngày cuối. Ngày lễ / ngày nghỉ tuần tô xám, không tính công.
 * value = { tu, den }, onChange({ tu, den }).
 */
export default function ChonKhoangNgay({ tu, den, onChange, le, congNgay, napNam }) {
  const [thang, setThang] = useState(() => { const d = ngayCua(tu); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  // đổi từ bên ngoài (bấm ngày trên lịch lớn) → nhảy tới tháng đó
  useEffect(() => { const d = ngayCua(tu); setThang({ nam: d.getFullYear(), thang: d.getMonth() + 1 }); }, [tu]);
  useEffect(() => { napNam(thang.nam); }, [thang.nam, napNam]);
  const doi = (n) => setThang(({ nam, thang: t }) => { const d = new Date(nam, t - 1 + n, 1); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  const chon = (ngay) => {
    if (tu !== den || ngay === tu) return onChange({ tu: ngay, den: ngay });
    onChange(ngay < tu ? { tu: ngay, den: tu } : { tu, den: ngay });
  };

  return (
    <div className="rounded-lg border border-slate-200 p-3">
      <div className="mb-2 grid grid-cols-2 gap-2 text-[13px]">
        <div><div className="text-[11px] text-slate-500">Từ ngày</div><div className="so font-semibold">{nhanNgay(tu)}</div></div>
        <div><div className="text-[11px] text-slate-500">Đến ngày</div><div className="so font-semibold">{nhanNgay(den)}</div></div>
      </div>
      <div className="mb-1 flex items-center justify-between">
        <button type="button" onClick={() => doi(-1)} className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label="Tháng trước"><ChevronLeft className="size-4" /></button>
        <span className="text-[13px] font-semibold">Tháng {thang.thang}, {thang.nam}</span>
        <button type="button" onClick={() => doi(1)} className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label="Tháng sau"><ChevronRight className="size-4" /></button>
      </div>
      <div className="grid grid-cols-7 gap-0.5 text-center">
        {DAU_TUAN.map((t) => <div key={t} className="py-1 text-[10.5px] font-semibold text-slate-500">{t}</div>)}
        {oThang(thang.nam, thang.thang).map((o) => {
          const trong = o.ngay >= tu && o.ngay <= den; const mut = o.ngay === tu || o.ngay === den;
          const nghi = congNgay(o.ngay) === 0;
          return (
            <button key={o.ngay} type="button" onClick={() => chon(o.ngay)} title={le[o.ngay] || (nghi ? 'Ngày nghỉ theo lịch' : undefined)}
              aria-pressed={trong} aria-label={nhanNgay(o.ngay) + (le[o.ngay] ? ` — ${le[o.ngay]}` : '')}
              className={clsx('so relative h-8 rounded text-[12.5px]', !o.trongThang && 'opacity-40',
                mut ? 'bg-accent-600 font-semibold text-white' : trong ? (nghi ? 'bg-accent-50 text-slate-400' : 'bg-accent-50 font-medium text-accent-700') : nghi ? 'text-slate-400 hover:bg-slate-100' : 'hover:bg-slate-100')}>
              {o.so}
              {le[o.ngay] && <span className={clsx('absolute bottom-0.5 left-1/2 size-1 -translate-x-1/2 rounded-full', mut ? 'bg-white' : 'bg-orange-500')} />}
            </button>
          );
        })}
      </div>
      <p className="mt-2 text-[11px] text-slate-500">Bấm ngày đầu rồi ngày cuối. Ngày xám là ngày nghỉ theo lịch, chấm cam là ngày lễ — không trừ phép.</p>
    </div>
  );
}
