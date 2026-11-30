import { Hand } from 'lucide-react';
import { chuCaiDau } from '../../lib/dinhDang';
import { ChuCai } from '../HuyHieu';

/** Người khác đang kéo / đang xem một thẻ (283, presence): nhãn "X đang kéo" + tối đa 3 avatar "đang xem". Một dòng riêng, không đè chữ. */
export default function DangTuongTac({ ds, className = '' }) {
  if (!ds?.length) return null;
  const keo = ds.filter((k) => k.keo).map((k) => k.ten);
  const xem = ds.filter((k) => !k.keo);
  const tenXem = xem.map((k) => k.ten).join(', ');
  return (
    <div className={`flex min-w-0 items-center gap-1.5 text-[11px] font-medium ${className}`}>
      {keo.length > 0 && <span className="inline-flex min-w-0 items-center gap-1 rounded-md bg-violet-50 px-1.5 py-0.5 text-violet-700" title={`${keo.join(', ')} đang kéo thẻ này`}>
        <Hand className="size-3 shrink-0" aria-hidden /><span className="truncate">{keo.join(', ')} đang kéo</span></span>}
      {xem.length > 0 && <span className="ml-auto inline-flex shrink-0 items-center gap-1 text-slate-500" title={`${tenXem} đang xem`} role="img" aria-label={`${tenXem} đang xem`}>
        <span className="flex -space-x-1.5">{xem.slice(0, 3).map((k) => <span key={k.key} className="rounded-full ring-2 ring-white"><ChuCai chu={chuCaiDau(k.ten)} co="ti" /></span>)}</span>
        {xem.length > 3 ? `+${xem.length - 3}` : 'đang xem'}</span>}
    </div>
  );
}
