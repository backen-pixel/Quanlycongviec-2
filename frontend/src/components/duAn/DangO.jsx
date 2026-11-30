/**
 * "Dự án đang ở đâu" (docs/22 mục 1a, theo bộ thiết kế Stitch của dự án): nhãn PHẦN có màu + biểu tượng (CRM lam · Sản xuất chàm ·
 * Lắp đặt ngọc · Kế toán lục), tên GIAI ĐOẠN đang đứng, và dải 7 chấm hành trình (đã qua = lục, đang đứng = chấm to màu của phần).
 * Màu chỉ đi kèm chữ, không dùng màu thay chữ.
 */
import clsx from 'clsx';
import { CircleCheck, Factory, Handshake, Landmark, Truck } from 'lucide-react';
import { homNay } from '../../lib/dinhDang';
import { CHANG7, dangO, soNgayCho } from '../../lib/duAn';

// lớp viết đủ để Tailwind sinh: [nền nhãn, chấm đang đứng, chữ tiêu đề nhóm]
export const MAU_PHAN = {
  crm: ['bg-blue-50 text-blue-700 ring-blue-200', 'bg-blue-600 ring-blue-200', 'text-blue-700'],
  san_xuat: ['bg-indigo-50 text-indigo-700 ring-indigo-200', 'bg-indigo-600 ring-indigo-200', 'text-indigo-700'],
  ldvc: ['bg-teal-50 text-teal-700 ring-teal-200', 'bg-teal-600 ring-teal-200', 'text-teal-700'],
  ke_toan: ['bg-emerald-50 text-emerald-700 ring-emerald-200', 'bg-emerald-600 ring-emerald-200', 'text-emerald-700'],
  xong: ['bg-slate-100 text-slate-600 ring-slate-200', 'bg-slate-500 ring-slate-200', 'text-slate-600'],
};
export const ICON_PHAN = { crm: Handshake, san_xuat: Factory, ldvc: Truck, ke_toan: Landmark, xong: CircleCheck };

export function NhanPhan({ phan, ten }) {
  const Icon = ICON_PHAN[phan];
  return (
    <span className={clsx('inline-flex h-6 shrink-0 items-center gap-1 rounded-full px-2 text-[12px] font-semibold ring-1', MAU_PHAN[phan][0])}>
      <Icon className="size-3.5" aria-hidden />{ten}</span>
  );
}

/** Nhãn phần + tên giai đoạn (+ tên chặng nếu khác, + đã đứng mấy ngày). `gon`: một dòng, cho thẻ Kanban. */
export function DangO({ p, gon }) {
  const o = dangO(p);
  const n = soNgayCho(p, homNay());
  const phu = [o.tenChang !== o.giaiDoan && o.tenChang, n ? `${n} ngày` : null].filter(Boolean).join(' · ');
  return (
    <span className="block min-w-0">
      <span className="flex min-w-0 items-center gap-1.5">
        <NhanPhan phan={o.phan} ten={o.tenPhan} />
        <span className="truncate text-[13.5px] font-semibold text-navy-900" title={o.giaiDoan}>{o.giaiDoan}</span>
        {gon && phu && <span className="so shrink-0 text-xs text-slate-500">· {phu}</span>}
      </span>
      {!gon && phu && <span className="so mt-0.5 block truncate text-xs text-slate-500">{phu}</span>}
    </span>
  );
}

/** Dải 7 chấm của hành trình: chặng đã qua tô lục, chặng đang đứng chấm to màu của phần, chặng sau viền xám. */
export function ChamHanhTrinh({ p }) {
  const o = dangO(p);
  return (
    <span className="flex items-center" role="img" aria-label={`Hành trình: đang ở ${o.tenChang} (bước ${o.viTri + 1} trên ${CHANG7.length})`}>
      {CHANG7.map(([ma, ten], i) => (
        <span key={ma} className="flex items-center" title={ten}>
          {i > 0 && <span className={clsx('h-0.5 w-2.5', i <= o.viTri ? 'bg-emerald-400' : 'bg-slate-200')} />}
          <span className={clsx('rounded-full', i < o.viTri ? 'size-2 bg-emerald-500' : i === o.viTri ? clsx('size-3 ring-2', MAU_PHAN[o.phan][1]) : 'size-2 border border-slate-300 bg-white')} />
        </span>))}
    </span>
  );
}
