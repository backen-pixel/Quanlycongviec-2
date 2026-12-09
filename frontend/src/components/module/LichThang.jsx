import { useState } from 'react';
import clsx from 'clsx';
import { CalendarDays, ChevronLeft, ChevronRight } from 'lucide-react';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { DAU_TUAN, ngayCua, oThang } from '../../lib/lich';
import { Nhan } from '../HuyHieu';

const TOI_DA = 3;
const MAU_LOAI = { thang: 'border-emerald-200 bg-emerald-50 text-emerald-800', huy: 'border-slate-200 bg-slate-100 text-slate-500 line-through' };

/**
 * Kiểu xem "Lịch" (170) cho module bật chuc_nang.lich (Không gian chung, Sự kiện, Kế hoạch): thẻ xếp theo hạn chót trong lưới tháng.
 * ds = thẻ đã lọc ở trang module; tenBuoc = { id bước: bước } để tô thẻ đã xong / huỷ. Bấm thẻ → mở chi tiết.
 * 240: dùng lại cho việc của một thẻ — donVi = "việc", goiY = câu sau số mục chưa có hạn; mục không có số (so) thì không hiện #.
 */
export default function LichThang({ ds, tenBuoc, onMo, donVi = 'thẻ', goiY = ' — xem ở Kanban / Danh sách' }) {
  const [thang, setThang] = useState(() => { const d = new Date(); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  const [chon, setChon] = useState(homNay());
  const doi = (n) => setThang(({ nam, thang: t }) => { const d = new Date(nam, t - 1 + n, 1); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  const veHomNay = () => { const d = new Date(); setThang({ nam: d.getFullYear(), thang: d.getMonth() + 1 }); setChon(homNay()); };
  // Lắp đặt: thẻ có ngày lắp thì đặt theo ngày lắp, không thì theo hạn chót
  const ngayCuaThe = (b) => b.ngay_lap || b.du_lieu?.ngay_lap || b.han_chot;
  const theNgay = (ngay) => ds.filter((b) => ngayCuaThe(b) === ngay);
  const khongNgay = ds.filter((b) => !ngayCuaThe(b)).length;
  const dsChon = theNgay(chon);
  const phu = (b) => [b.so && `#${b.so}`, tenBuoc[b.buoc_id]?.ten].filter(Boolean).join(' · ');

  const the = (b, nho) => (
    <button key={b.id} onClick={() => onMo(b.id)} title={`${b.tieu_de} — ${phu(b)}`}
      className={clsx('block w-full truncate rounded border text-left font-medium hover:border-accent-600/50',
        nho ? 'px-1.5 py-0.5 text-[11px]' : 'px-3 py-2 text-[13px]', MAU_LOAI[tenBuoc[b.buoc_id]?.loai] || 'border-accent-100 bg-accent-50 text-accent-700')}>
      {b.tieu_de}{!nho && <span className="ml-2 font-normal text-slate-500">{phu(b)}</span>}
    </button>
  );

  return (
    <section className="the min-w-0 overflow-hidden">
      <div className="flex flex-wrap items-center gap-2 border-b border-slate-200 px-4 py-3">
        <button onClick={() => doi(-1)} className="rounded border border-slate-200 p-1.5 text-slate-500 hover:bg-slate-50" aria-label="Tháng trước"><ChevronLeft className="size-4" /></button>
        <h2 className="so min-w-[130px] text-center font-semibold">Tháng {thang.thang}, {thang.nam}</h2>
        <button onClick={() => doi(1)} className="rounded border border-slate-200 p-1.5 text-slate-500 hover:bg-slate-50" aria-label="Tháng sau"><ChevronRight className="size-4" /></button>
        <button onClick={veHomNay} className="nut nut-phu !h-8 !px-3"><CalendarDays className="size-4" aria-hidden />Hôm nay</button>
        {khongNgay > 0 && <span className="ml-auto text-xs text-slate-500">{khongNgay} {donVi} chưa có hạn{goiY}</span>}
      </div>
      <div className="grid grid-cols-7 border-b border-slate-100 bg-slate-50 text-center text-[11px] font-semibold uppercase tracking-wide text-slate-500">
        {DAU_TUAN.map((t) => <div key={t} className={clsx('py-2', t === 'CN' && 'text-rose-500')}>{t}</div>)}
      </div>
      <div className="grid grid-cols-7">
        {oThang(thang.nam, thang.thang).map((c) => {
          const x = c.trongThang ? theNgay(c.ngay) : [];
          return (
            <div key={c.ngay} role="button" tabIndex={0} aria-pressed={c.ngay === chon} aria-label={`${ngayVN(c.ngay)}, ${x.length} ${donVi}`}
              onClick={() => { if (!c.trongThang) setThang({ nam: ngayCua(c.ngay).getFullYear(), thang: ngayCua(c.ngay).getMonth() + 1 }); setChon(c.ngay); }}
              onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); setChon(c.ngay); } }}
              className={clsx('flex min-h-[64px] cursor-pointer select-none flex-col border-b border-r border-slate-100 bg-white p-1 sm:min-h-[104px] sm:p-1.5',
                !c.trongThang && 'opacity-40', c.ngay === chon ? 'relative z-[1] ring-2 ring-inset ring-accent-600' : 'hover:bg-accent-50/30')}>
              <span className={clsx('so inline-flex size-6 items-center justify-center rounded-full text-xs font-semibold',
                c.ngay === homNay() ? 'bg-accent-600 text-white' : c.thu === 0 ? 'text-rose-500' : 'text-slate-800')}>{c.so}</span>
              {/* màn hẹp: chấm + số thẻ; chi tiết ở khung ngày đang chọn */}
              {x.length > 0 && <span className="mt-1 flex items-center gap-1 text-[11px] font-semibold text-slate-600 sm:hidden"><span className="size-1.5 rounded-full bg-accent-600" />{x.length}</span>}
              <div className="mt-1 hidden min-w-0 space-y-0.5 sm:block" onClick={(e) => e.stopPropagation()}>
                {x.slice(0, TOI_DA).map((b) => the(b, true))}
                {x.length > TOI_DA && <button onClick={() => setChon(c.ngay)} className="px-1.5 text-[11px] font-medium text-slate-500 hover:text-accent-700">+{x.length - TOI_DA} {donVi}</button>}
              </div>
            </div>
          );
        })}
      </div>
      <div className="border-t border-slate-200 p-4">
        <div className="mb-2 flex items-center gap-2"><h3 className="font-semibold">{ngayVN(chon)}</h3>{dsChon.length > 0 && <Nhan mau="lam">{dsChon.length} {donVi}</Nhan>}</div>
        {dsChon.length ? <div className="space-y-1.5">{dsChon.map((b) => the(b, false))}</div>
          : <p className="text-[13px] text-slate-500">Không có {donVi} nào hạn ngày này.</p>}
      </div>
    </section>
  );
}
