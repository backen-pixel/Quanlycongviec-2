/**
 * "Dự án đang ở đâu" (docs/22 mục 1a, theo bộ thiết kế Stitch của dự án): nhãn PHẦN có màu + biểu tượng (CRM lam · Sản xuất chàm ·
 * Lắp đặt ngọc · Kế toán lục) và tên GIAI ĐOẠN đang đứng. (Dải 7 chấm từng có ở đây đã bỏ khỏi danh sách gọn, docs/30.)
 * Màu chỉ đi kèm chữ, không dùng màu thay chữ.
 */
import clsx from 'clsx';
import { CircleCheck, Factory, Handshake, Landmark, Truck } from 'lucide-react';
import { homNay } from '../../lib/dinhDang';
import { dangO, soNgayCho } from '../../lib/duAn';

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

/** Nhãn phần + tên giai đoạn (+ tên chặng nếu khác, + đã đứng mấy ngày).
 *  Không cắt chữ: thẻ hẹp (Kanban, xem Hạn) thì tên giai đoạn xuống dòng cạnh nhãn, dòng phụ nằm dòng dưới — đọc đủ, không phải rê chuột.
 *  `gon` giữ trong chữ ký cho chỗ gọi cũ; cách trình bày nay như nhau. */
export function DangO({ p }) {
  const o = dangO(p);
  const n = soNgayCho(p, homNay());
  const phu = [o.tenChang !== o.giaiDoan && o.tenChang, n ? `${n} ngày` : null].filter(Boolean).join(' · ');
  return (
    <span className="block min-w-0">
      <span className="flex min-w-0 flex-wrap items-center gap-x-1.5 gap-y-0.5">
        <NhanPhan phan={o.phan} ten={o.tenPhan} />
        <span className="min-w-0 text-[13.5px] font-semibold leading-snug text-navy-900">{o.giaiDoan}</span>
      </span>
      {phu && <span className="so mt-0.5 block text-xs text-slate-500">{phu}</span>}
    </span>
  );
}
