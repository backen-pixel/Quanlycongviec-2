/**
 * Lịch công đoạn (277, theo QLCV1 "Lịch theo lắp" trên dự án Sản xuất) — cột Thông tin của thẻ Sản xuất / Lắp đặt.
 * Hạn từng cột = ngày lắp − số ngày trước lắp (Cài đặt → Hạn xử lý): cột đã qua ✓, cột đang đứng tô đậm, chưa xong mà quá hạn đỏ.
 * Việc của cột cũng lấy hạn này (277, trigger) — đổi ngày lắp ở deal thì cả lịch lẫn hạn việc dời theo.
 */
import clsx from 'clsx';
import { CalendarClock, CheckCircle2, Circle, CircleDot } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { lichCongDoan, quyDinh7Ngay } from '../../../lib/keHoachSx';

const dm = (iso) => ngayVN(iso).slice(0, 5);

export default function LichCongDoan({ the: d, module }) {
  const pl = module.buoc?.find((b) => b.id === d.buoc_id)?.pipeline_id;
  const buoc = (module.buoc || []).filter((b) => (!pl || b.pipeline_id === pl) && b.loai !== 'huy');
  const hom = homNay();
  const ds = lichCongDoan(buoc, d.buoc_id, d.ngay_lap, hom);
  const con = d.ngay_lap ? Math.round((new Date(`${d.ngay_lap}T00:00`) - new Date(`${hom}T00:00`)) / 864e5) : null;
  return (
    <div className="rounded-lg border border-slate-200 px-3 py-2.5">
      <p className="flex items-center gap-1.5 text-[12px] font-semibold uppercase tracking-wide text-slate-500">
        <CalendarClock className="size-3.5" aria-hidden />Lịch công đoạn
        {con != null && !d.ket_thuc_luc && <span className={clsx('ml-auto normal-case tracking-normal', con < 0 ? 'text-rose-600' : con <= 3 ? 'text-amber-700' : 'text-slate-500')}>
          {con < 0 ? `qua ngày lắp ${-con} ngày` : con === 0 ? 'lắp hôm nay' : `còn ${con} ngày tới lắp`}</span>}</p>
      {!d.ngay_lap ? <p className="mt-1 text-[13px] text-slate-500">Chưa có ngày lắp — hạn từng cột chưa tính.</p>
        : !ds.length ? <p className="mt-1 text-[13px] text-slate-500">Chưa cột nào cài số ngày trước lắp (Cài đặt → Hạn xử lý).</p> : (
        <ol className="mt-1.5 space-y-1 text-[13px]" aria-label="Hạn từng cột theo ngày lắp">
          {ds.map((r) => (
            <li key={r.id} className={clsx('flex items-center gap-2', r.dang && 'font-semibold text-navy-900', r.xong && 'text-slate-400')}>
              {r.xong ? <CheckCircle2 className="size-4 shrink-0 text-emerald-500" aria-label="đã qua" />
                : r.dang ? <CircleDot className="size-4 shrink-0 text-accent-600" aria-label="đang ở" /> : <Circle className="size-4 shrink-0 text-slate-300" aria-hidden />}
              <span className="min-w-0 flex-1 truncate">{r.ten}</span>
              {r.tre && <span className="text-[11px] font-semibold text-rose-600">trễ</span>}
              <span className={clsx('so w-12 text-right', r.tre && 'font-semibold text-rose-600')}>{ngayVN(r.ngay).slice(0, 5)}</span>
            </li>))}
          <li className="flex items-center gap-2 border-t border-slate-100 pt-1 font-semibold text-indigo-900">
            <CalendarClock className="size-4 shrink-0" aria-hidden /><span className="flex-1">Lắp đặt tại nhà khách</span>
            <span className="so w-12 text-right">{ngayVN(d.ngay_lap).slice(0, 5)}</span></li>
        </ol>)}
      {/* 280: quy định 7 ngày tính lùi từ ngày lắp — để đối chiếu với hạn từng cột ở trên (cột chưa cài số ngày thì đây là mốc tham chiếu) */}
      {d.ngay_lap && (
        <div className="mt-2 border-t border-slate-100 pt-1.5">
          <p className="text-[11px] font-semibold uppercase tracking-wide text-slate-500">Quy định 7 ngày</p>
          <ol className="mt-1 flex flex-wrap gap-1" aria-label="Các mốc theo quy định 7 ngày">
            {quyDinh7Ngay(d.ngay_lap, null).buoc.map((b) => {
              const dang = !d.ket_thuc_luc && (!b.tu || b.tu <= hom) && hom <= b.den;
              return (
                <li key={b.ten} aria-current={dang ? 'step' : undefined} title={b.tu && b.tu !== b.den ? `${ngayVN(b.tu)} – ${ngayVN(b.den)}` : `${b.tu ? '' : 'đến '}${ngayVN(b.den)}`}
                  className={clsx('rounded border px-1.5 py-0.5 text-[11px]', dang ? 'border-accent-600 bg-accent-50 font-semibold text-accent-700' : b.den < hom ? 'border-slate-200 text-slate-400' : 'border-slate-200 text-slate-600')}>
                  {b.ten} <span className="so">{b.tu && b.tu !== b.den ? `${dm(b.tu)}–${dm(b.den)}` : `${b.tu ? '' : '≤'}${dm(b.den)}`}</span></li>);
            })}
          </ol>
        </div>)}
    </div>
  );
}
