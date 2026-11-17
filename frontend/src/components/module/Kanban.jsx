import { useState } from 'react';
import clsx from 'clsx';
import { CalendarClock, CheckCircle2, MessageSquare, Plus, XCircle } from 'lucide-react';
import { chuCaiDau, ngayVN } from '../../lib/dinhDang';
import { ketThuc, nhomHan, tienGon, UU_TIEN } from '../../lib/module';
import { ChuCai } from '../HuyHieu';

/** Thẻ bản ghi dùng chung cho Kanban / Hoạt động. */
export function TheBanGhi({ b, onMo, keo }) {
  const han = nhomHan(b.han_chot);
  return (
    <button type="button" draggable={!!keo} onDragStart={keo ? (e) => { e.dataTransfer.setData('text/plain', b.id); keo(b.id); } : undefined}
      onDragEnd={keo ? () => keo(null) : undefined} onClick={() => onMo(b.id)}
      className="block w-full rounded-lg border border-slate-200 bg-white p-3 text-left shadow-[0_1px_2px_rgba(15,23,42,.06)] transition hover:-translate-y-px hover:border-accent-600/50 hover:shadow-md">
      <div className="mb-1 flex items-start gap-2">
        <span className="so shrink-0 text-[11px] font-semibold text-slate-400">#{b.so}</span>
        <span className="min-w-0 flex-1 text-[13px] font-semibold leading-snug">{b.tieu_de}</span>
        {b.uu_tien === 'cao' && <span className={clsx('text-[10.5px] font-bold', UU_TIEN.cao[1])}>!</span>}
      </div>
      {b.gia_tri != null && <div className="so mb-1 text-[13px] font-semibold text-emerald-700">{Number(b.gia_tri).toLocaleString('vi-VN')} đ</div>}
      <div className="flex items-center gap-2 text-[11.5px] text-slate-500">
        {b.han_chot && <span className={clsx('flex items-center gap-1', !b.ket_thuc_luc && han === 'qua_han' && 'font-semibold text-rose-600', !b.ket_thuc_luc && han === 'hom_nay' && 'font-semibold text-amber-600')}>
          <CalendarClock className="size-3.5" aria-hidden />{ngayVN(b.han_chot).slice(0, 5)}</span>}
        {b.so_binh_luan > 0 && <span className="flex items-center gap-0.5"><MessageSquare className="size-3.5" aria-hidden />{b.so_binh_luan}</span>}
        <span className="ml-auto">{b.phu_trach ? <span title={b.phu_trach}><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" /></span> : <span className="rounded bg-amber-50 px-1.5 py-0.5 text-[10.5px] font-semibold text-amber-700">Chưa giao</span>}</span>
      </div>
    </button>
  );
}

function TaoNhanh({ onTao }) {
  const [mo, setMo] = useState(false);
  const [t, setT] = useState('');
  if (!mo) return <button onClick={() => setMo(true)} className="flex w-full items-center justify-center gap-1 rounded-lg border border-dashed border-slate-300 py-1.5 text-[12.5px] font-semibold text-slate-500 hover:border-accent-600 hover:text-accent-700"><Plus className="size-4" aria-hidden />Tạo nhanh</button>;
  return (
    <form onSubmit={async (e) => { e.preventDefault(); if (t.trim() && await onTao(t.trim())) { setT(''); setMo(false); } }} className="space-y-1.5">
      <input autoFocus value={t} onChange={(e) => setT(e.target.value)} onKeyDown={(e) => e.key === 'Escape' && setMo(false)} maxLength={300}
        placeholder="Tiêu đề, Enter để tạo" className="o-nhap !h-9 text-[13px]" aria-label="Tiêu đề bản ghi mới" />
    </form>
  );
}

export default function Kanban({ buoc, ds, hienKetThuc, onMo, onChuyen, onTao, coTao }) {
  const [keo, setKeo] = useState(null);
  const [tren, setTren] = useState(null);
  const cot = buoc.filter((b) => hienKetThuc || !ketThuc(b));
  const cuoi = buoc.filter(ketThuc);
  const tha = (buocId) => (e) => { e.preventDefault(); const id = e.dataTransfer.getData('text/plain'); setTren(null); setKeo(null); if (id) onChuyen(id, buocId); };
  const vung = (buocId) => ({ onDragOver: (e) => { e.preventDefault(); setTren(buocId); }, onDragLeave: () => setTren(null), onDrop: tha(buocId) });

  return (
    <div className="relative">
      <div className="hien-dan flex gap-3 overflow-x-auto pb-3">
        {cot.map((g, i) => {
          const dsCot = ds.filter((b) => b.buoc_id === g.id);
          const tong = dsCot.reduce((a, b) => a + Number(b.gia_tri || 0), 0);
          return (
            <section key={g.id} {...vung(g.id)} aria-label={`Giai đoạn ${g.ten}`}
              className={clsx('flex w-72 shrink-0 flex-col rounded-xl bg-slate-100/70 p-2 transition', tren === g.id && 'bg-accent-50 ring-2 ring-accent-600/40')}>
              <header className={clsx('mb-2 rounded-lg border-t-4 bg-white px-3 py-2', g.loai === 'thang' ? 'border-emerald-500' : g.loai === 'huy' ? 'border-rose-400' : 'border-accent-600')}>
                <div className="flex items-center gap-2"><h3 className="min-w-0 flex-1 truncate text-[13px] font-bold">{g.ten}</h3><span className="so rounded-full bg-slate-100 px-2 text-[11.5px] font-semibold text-slate-600">{dsCot.length}</span></div>
                {tong > 0 && <div className="so mt-0.5 text-[12px] font-semibold text-emerald-700">{tienGon(tong)} đ</div>}
              </header>
              {i === 0 && coTao && !ketThuc(g) && <div className="mb-2"><TaoNhanh onTao={(t) => onTao(t, g.id)} /></div>}
              <div className="flex min-h-[80px] flex-1 flex-col gap-2">
                {dsCot.map((b) => <TheBanGhi key={b.id} b={b} onMo={onMo} keo={setKeo} />)}
                {!dsCot.length && <p className="rounded-lg border border-dashed border-slate-300 py-8 text-center text-[12px] text-slate-400">Kéo thẻ vào đây</p>}
              </div>
            </section>
          );
        })}
      </div>
      {/* đang kéo: hiện vùng thả cho giai đoạn kết thúc (giống Bitrix) */}
      {keo && !hienKetThuc && (
        <div className="sticky bottom-3 z-10 mt-2 grid grid-cols-2 gap-3">
          {cuoi.map((g) => (
            <div key={g.id} {...vung(g.id)} className={clsx('flex h-16 items-center justify-center gap-2 rounded-xl border-2 border-dashed text-[14px] font-bold shadow-lg backdrop-blur',
              g.loai === 'thang' ? 'border-emerald-400 bg-emerald-50/95 text-emerald-700' : 'border-rose-300 bg-rose-50/95 text-rose-700',
              tren === g.id && 'scale-[1.02] ring-4 ring-current/20')}>
              {g.loai === 'thang' ? <CheckCircle2 className="size-5" aria-hidden /> : <XCircle className="size-5" aria-hidden />}{g.ten}
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
