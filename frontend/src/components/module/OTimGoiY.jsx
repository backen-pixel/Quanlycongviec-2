import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { Search } from 'lucide-react';
import { khopTim, tachTim } from '../../lib/timThe';
import { CHU_TIM } from './DaiSoLieuModule';

const NHOM_GD = { lead: ['Lead', 'bg-sky-50 text-sky-700'], deal: ['Deal', 'bg-violet-50 text-violet-700'], khach: ['Khách', 'bg-emerald-50 text-emerald-700'] };
const so_ = (t) => (t || '').replace(/\D/g, '');

/** Ô tìm có gợi ý (combobox): gõ là hiện tối đa 8 thẻ khớp trên mọi Lead / Deal / Khách (không theo bộ lọc) — bấm hoặc ↑↓ + Enter để mở thẻ,
 *  Esc đóng. Bảng bên dưới vẫn lọc theo ô tìm như cũ. Khớp dùng lib/timThe (tên, SĐT, #số, phụ trách… không dấu). */
export default function OTimGoiY({ tim, setTim, ds, tenBuoc, onMo, maMod }) {
  const [mo, setMo] = useState(false);
  const [chon, setChon] = useState(0);
  const goiY = useMemo(() => {
    const tu = tachTim(tim);
    if (!tu.length || !ds) return [];
    const ma = tim.trim().replace(/^#/, '');
    return ds.filter((b) => khopTim(b, tu, tenBuoc[b.buoc_id]?.ten))
      // đúng mã lên đầu, rồi thẻ đang mở, rồi mới cập nhật
      .sort((a, b) => (String(b.so) === ma) - (String(a.so) === ma) || !!a.ket_thuc_luc - !!b.ket_thuc_luc
        || String(b.cap_nhat_luc || '').localeCompare(String(a.cap_nhat_luc || '')));
  }, [tim, ds, tenBuoc]);
  useEffect(() => { setChon(0); }, [tim]);
  const hien = mo && tim.trim() && ds;
  const moThe = (b) => { setMo(false); onMo(b.id); };
  const phim = (e) => {
    if (!hien) return;
    if (e.key === 'ArrowDown') { e.preventDefault(); setChon((i) => Math.min(i + 1, Math.min(goiY.length, 8) - 1)); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setChon((i) => Math.max(i - 1, 0)); }
    else if (e.key === 'Enter' && goiY[chon]) { e.preventDefault(); moThe(goiY[chon]); }
    else if (e.key === 'Escape') { e.stopPropagation(); setMo(false); }
  };
  return (
    <div className="relative min-w-[200px] flex-1 sm:max-w-md" onBlur={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) setMo(false); }}>
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input type="search" value={tim} onChange={(e) => { setTim(e.target.value); setMo(true); }} onFocus={() => setMo(true)} onKeyDown={phim}
        placeholder={CHU_TIM(maMod)} title="Gõ nhiều từ để thu hẹp, vd: lan 0903 — không cần dấu"
        aria-label="Tìm bản ghi" role="combobox" aria-expanded={!!hien} aria-controls="goi-y-tim" aria-autocomplete="list"
        aria-activedescendant={hien && goiY[chon] ? `goi-y-${goiY[chon].id}` : undefined} className="o-nhap !h-10 pl-9 text-[13px]" />
      {hien && (
        <div className="absolute left-0 right-0 top-full z-30 mt-1.5 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-xl shadow-slate-900/10">
          {!goiY.length ? <p className="px-4 py-3 text-[13px] text-slate-500">Không có thẻ nào khớp "{tim.trim()}".</p> : (
            <ul id="goi-y-tim" role="listbox" aria-label="Gợi ý thẻ" className="max-h-96 overflow-y-auto py-1">
              {goiY.slice(0, 8).map((b, i) => {
                const gd = tenBuoc[b.buoc_id]; const nhom = NHOM_GD[gd?.nhom];
                return (
                  <li key={b.id} id={`goi-y-${b.id}`} role="option" aria-selected={i === chon}>
                    <button type="button" tabIndex={-1} onMouseEnter={() => setChon(i)} onMouseDown={(e) => e.preventDefault()} onClick={() => moThe(b)}
                      className={clsx('flex w-full items-start gap-3 px-3 py-2 text-left', i === chon ? 'bg-accent-50' : 'hover:bg-slate-50')}>
                      <span className="so mt-0.5 w-11 shrink-0 text-[12px] font-semibold text-slate-400">#{b.so}</span>
                      <span className="min-w-0 flex-1">
                        <span className={clsx('block truncate text-[13.5px] font-semibold', b.ket_thuc_luc ? 'text-slate-500' : 'text-slate-900')}>{b.tieu_de}</span>
                        <span className="block truncate text-[12px] text-slate-500">
                          {[b.khach_ten && !b.tieu_de.includes(b.khach_ten) && b.khach_ten, b.khach_sdt && !so_(b.tieu_de).includes(so_(b.khach_sdt)) && b.khach_sdt,
                            b.phu_trach ? `PT: ${b.phu_trach}` : 'Chưa giao'].filter(Boolean).join(' · ')}</span>
                      </span>
                      <span className="flex shrink-0 flex-col items-end gap-1">
                        {nhom && <span className={clsx('rounded px-1.5 py-0.5 text-[10.5px] font-bold uppercase', nhom[1])}>{nhom[0]}</span>}
                        {gd && <span className="max-w-[9rem] truncate text-[11px] text-slate-500">{gd.ten}</span>}
                      </span>
                    </button>
                  </li>);
              })}
            </ul>)}
          {goiY.length > 0 && <p className="border-t border-slate-100 bg-slate-50 px-3 py-1.5 text-[11px] text-slate-500">
            {goiY.length > 8 ? `${goiY.length} thẻ khớp — hiện 8 thẻ đầu · ` : `${goiY.length} thẻ khớp · `}↑↓ chọn · Enter mở · Esc đóng</p>}
        </div>)}
    </div>
  );
}
