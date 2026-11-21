/**
 * Thanh chọn kỳ cho trang Tổng quan (052) và Báo cáo (053) module: Tháng này / Tháng trước / 30 ngày / Quý này / Tuỳ chỉnh.
 * Chọn kỳ không phải bộ lọc (docs/05 §9) nên đặt cạnh tiêu đề, không nằm trong HopLoc. Giá trị ISO yyyy-mm-dd.
 */
import { useState } from 'react';
import clsx from 'clsx';
import ONgay from '../ONgay';
import { ymd } from '../../lib/lich';

const KY = [
  ['thang_nay', 'Tháng này', (n) => [new Date(n.getFullYear(), n.getMonth(), 1), new Date(n.getFullYear(), n.getMonth() + 1, 0)]],
  ['thang_truoc', 'Tháng trước', (n) => [new Date(n.getFullYear(), n.getMonth() - 1, 1), new Date(n.getFullYear(), n.getMonth(), 0)]],
  ['ngay_30', '30 ngày', (n) => [new Date(n.getFullYear(), n.getMonth(), n.getDate() - 29), n]],
  ['quy_nay', 'Quý này', (n) => { const q = Math.floor(n.getMonth() / 3) * 3; return [new Date(n.getFullYear(), q, 1), new Date(n.getFullYear(), q + 3, 0)]; }],
];
/** Kỳ mặc định (tháng này) — trang dùng làm giá trị khởi tạo. */
export const kyMacDinh = () => { const [a, b] = KY[0][2](new Date()); return { tu: ymd(a), den: ymd(b) }; };

export default function ChonKy({ tu, den, onChange }) {
  const [ma, setMa] = useState('thang_nay');
  const chon = (k, tinh) => { setMa(k); const [a, b] = tinh(new Date()); onChange({ tu: ymd(a), den: ymd(b) }); };
  return (
    <div className="flex flex-wrap items-center gap-2" role="group" aria-label="Chọn kỳ">
      <div className="flex rounded-lg border border-slate-200 bg-white p-0.5 text-[13px]">
        {KY.map(([k, nhan, tinh]) => (
          <button key={k} type="button" onClick={() => chon(k, tinh)} aria-pressed={ma === k}
            className={clsx('rounded-md px-2.5 py-1.5 font-medium', ma === k ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-100')}>{nhan}</button>
        ))}
        <button type="button" onClick={() => setMa('tuy_chinh')} aria-pressed={ma === 'tuy_chinh'}
          className={clsx('rounded-md px-2.5 py-1.5 font-medium', ma === 'tuy_chinh' ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-100')}>Tuỳ chỉnh</button>
      </div>
      {ma === 'tuy_chinh' && (
        <div className="flex items-center gap-1.5 text-[13px]">
          <ONgay value={tu} max={den} aria-label="Từ ngày" className="o-nhap !h-9 w-36" onChange={(e) => e.target.value && onChange({ tu: e.target.value, den })} />
          <span className="text-slate-500">–</span>
          <ONgay value={den} min={tu} aria-label="Đến ngày" className="o-nhap !h-9 w-36" onChange={(e) => e.target.value && onChange({ tu, den: e.target.value })} />
        </div>
      )}
    </div>
  );
}
