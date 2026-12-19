/**
 * "Còn thiếu gì để qua chặng đang làm" trên trục chính (620, docs/36 A2 đợt 1). CHỈ NHẮC — chưa chặn kéo thẻ.
 * ds = dieu_kien_chang(deal)[chặng]: [{ ma, ten, muc: 'chan' | 'nhac', dat }]. Điều kiện tiền chỉ có khi người xem được tiền (CSDL lọc).
 * Mức 'chan' ghi "sẽ chặn" (đợt 2, khi anh Hùng duyệt). Không có điều kiện nào cho chặng này → không hiện.
 */
import clsx from 'clsx';
import { CheckCircle2, CircleAlert, ListChecks } from 'lucide-react';

export default function ConThieu({ ds, tenChang }) {
  if (!ds?.length) return null;
  const thieu = ds.filter((x) => !x.dat);
  return (
    <div className="mb-3 flex flex-wrap items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 py-2" data-huong-dan="con-thieu-chang">
      <span className="flex items-center gap-1.5 text-[13px] font-semibold text-navy-900"><ListChecks className="size-4 text-slate-500" aria-hidden />
        Để qua chặng {tenChang}:</span>
      {!thieu.length && <span className="text-[13px] font-semibold text-emerald-700">đủ điều kiện</span>}
      {ds.map((x) => (
        <span key={x.ma} title={x.dat ? 'Đã đạt' : x.muc === 'chan' ? 'Thiếu — khi anh Hùng duyệt A2 đợt 2 sẽ chặn chuyển chặng' : 'Thiếu — chỉ nhắc'}
          className={clsx('inline-flex items-center gap-1 rounded-full border px-2.5 py-0.5 text-xs font-medium',
            x.dat ? 'border-emerald-200 bg-emerald-50 text-emerald-800' : x.muc === 'chan' ? 'border-rose-200 bg-rose-50 text-rose-700' : 'border-amber-200 bg-amber-50 text-amber-800')}>
          {x.dat ? <CheckCircle2 className="size-3.5" aria-hidden /> : <CircleAlert className="size-3.5" aria-hidden />}
          {x.ten}{!x.dat && x.muc === 'chan' && <span className="font-semibold"> · sẽ chặn</span>}
        </span>))}
    </div>
  );
}
