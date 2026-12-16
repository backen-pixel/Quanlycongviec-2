/**
 * Thanh chọn kỳ cho trang Tổng quan (052) và Báo cáo (053) module: Hôm nay / Tuần này / Tuần trước / Tháng này / Tháng trước / 30 ngày /
 * Quý này / Năm nay / Tuỳ chỉnh. Kỳ giữ trên URL (?from=&to=, hook useKyUrl) để đổi tab / gửi link không mất kỳ.
 * Chọn kỳ không phải bộ lọc (docs/05 §9) nên đặt cạnh tiêu đề, không nằm trong HopLoc. Giá trị ISO yyyy-mm-dd.
 */
import { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import ONgay from '../ONgay';
import { ymd } from '../../lib/lich';

const ngay = (n, them = 0) => new Date(n.getFullYear(), n.getMonth(), n.getDate() + them);
const dauTuan = (n) => ngay(n, -((n.getDay() + 6) % 7)); // tuần bắt đầu thứ Hai
const KY = [
  ['hom_nay', 'Hôm nay', (n) => [n, n]],
  ['tuan_nay', 'Tuần này', (n) => [dauTuan(n), ngay(dauTuan(n), 6)]],
  ['tuan_truoc', 'Tuần trước', (n) => [ngay(dauTuan(n), -7), ngay(dauTuan(n), -1)]],
  ['thang_nay', 'Tháng này', (n) => [new Date(n.getFullYear(), n.getMonth(), 1), new Date(n.getFullYear(), n.getMonth() + 1, 0)]],
  ['thang_truoc', 'Tháng trước', (n) => [new Date(n.getFullYear(), n.getMonth() - 1, 1), new Date(n.getFullYear(), n.getMonth(), 0)]],
  ['ngay_30', '30 ngày', (n) => [ngay(n, -29), n]],
  ['quy_nay', 'Quý này', (n) => { const q = Math.floor(n.getMonth() / 3) * 3; return [new Date(n.getFullYear(), q, 1), new Date(n.getFullYear(), q + 3, 0)]; }],
  ['nam_nay', 'Năm nay', (n) => [new Date(n.getFullYear(), 0, 1), new Date(n.getFullYear(), 11, 31)]],
];
const tinhKy = (tinh) => { const [a, b] = tinh(new Date()); return { tu: ymd(a), den: ymd(b) }; };
/** Kỳ mặc định (tháng này). */
export const kyMacDinh = () => tinhKy(KY[3][2]);

/** Kỳ liền trước, cùng số ngày (để so sánh). */
export function kyTruoc({ tu, den }) {
  const [a, b] = [tu, den].map((s) => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); });
  const soNgay = Math.round((b - a) / 864e5) + 1;
  return { tu: ymd(ngay(a, -soNgay)), den: ymd(ngay(a, -1)) };
}

const ISO = /^\d{4}-\d{2}-\d{2}$/;
/** Kỳ đọc / ghi trên URL (?from=&to=); URL thiếu hoặc sai thì dùng tháng này. Giữ các tham số khác của URL. */
export function useKyUrl() {
  const [tham, setTham] = useSearchParams();
  const tu = tham.get('from'); const den = tham.get('to');
  const ky = ISO.test(tu || '') && ISO.test(den || '') ? { tu, den } : kyMacDinh();
  const datKy = (k) => setTham((p) => { const q = new URLSearchParams(p); q.set('from', k.tu); q.set('to', k.den); return q; }, { replace: true });
  return [ky, datKy];
}

export default function ChonKy({ tu, den, onChange }) {
  // kỳ có sẵn nào khớp tu/den thì sáng nút đó (mở link / tải lại vẫn đúng); không khớp → Tuỳ chỉnh
  const khop = KY.find(([, , tinh]) => { const k = tinhKy(tinh); return k.tu === tu && k.den === den; })?.[0];
  const [tuyChinh, setTuyChinh] = useState(!khop);
  const ma = tuyChinh || !khop ? 'tuy_chinh' : khop;
  const chon = (tinh) => { setTuyChinh(false); onChange(tinhKy(tinh)); };
  return (
    <div className="flex flex-wrap items-center gap-2" role="group" aria-label="Chọn kỳ">
      <div className="flex max-w-full overflow-x-auto rounded-lg border border-slate-200 bg-white p-0.5 text-[13px]">
        {KY.map(([k, nhan, tinh]) => (
          <button key={k} type="button" onClick={() => chon(tinh)} aria-pressed={ma === k}
            className={clsx('shrink-0 whitespace-nowrap rounded-md px-2.5 py-1.5 font-medium', ma === k ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-100')}>{nhan}</button>
        ))}
        <button type="button" onClick={() => setTuyChinh(true)} aria-pressed={ma === 'tuy_chinh'}
          className={clsx('shrink-0 whitespace-nowrap rounded-md px-2.5 py-1.5 font-medium', ma === 'tuy_chinh' ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-100')}>Tuỳ chỉnh</button>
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
