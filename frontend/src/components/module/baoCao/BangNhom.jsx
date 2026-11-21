import clsx from 'clsx';
import { tienGon } from '../../../lib/module';

const NGUON = { facebook: 'Facebook', zalo: 'Zalo', khac: 'Nhập tay / khác' };
export const tenNguon = (ma) => NGUON[ma] || ma;

/** Cột của bảng nhóm (người / khu vực / nguồn): [khoá, nhãn, cách hiện]. Tiền chỉ khi được xem tiền. */
export function cotBang(xemTien) {
  return [
    ['moi', 'Mới', (v) => v], ['dang_mo', 'Đang mở', (v) => v], ['chot', 'Chốt', (v) => v],
    ...(xemTien ? [['gia_tri', 'Giá trị chốt', (v) => (v == null ? '—' : tienGon(v))]] : []),
    ['thua', 'Thua', (v) => v], ['ti_le_chot', 'Tỉ lệ chốt', (v) => (v == null ? '—' : `${v}%`)], ['qua_han', 'Quá hạn', (v) => v],
  ];
}

/** Tạo CSV (BOM UTF-8, dấu phẩy, bọc "" khi cần) từ bảng đang xem và tải về ngay tại trình duyệt. */
export function xuatCsv({ tenFile, nhanDau, ds, tong, xemTien }) {
  const o = (v) => { const s = v == null ? '' : String(v); return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; };
  const cot = cotBang(xemTien);
  const dong = [[nhanDau, ...cot.map(([, t]) => t)], ...ds.map((d) => [d.ten, ...cot.map(([k]) => d[k] ?? '')]), ['Tổng', ...cot.map(([k]) => tong[k] ?? '')]];
  const url = URL.createObjectURL(new Blob([`﻿${dong.map((r) => r.map(o).join(',')).join('\r\n')}`], { type: 'text/csv;charset=utf-8' }));
  Object.assign(document.createElement('a'), { href: url, download: tenFile }).click();
  URL.revokeObjectURL(url);
}

/** Bảng theo người / khu vực / nguồn: số căn phải, dòng tổng; thứ tự do API (chốt giảm dần). */
export default function BangNhom({ nhanDau, ds, tong, xemTien, tienMotPhan }) {
  const cot = cotBang(xemTien);
  if (!ds.length) return <p className="py-10 text-center text-[13px] text-slate-500">Chưa có thẻ nào trong kỳ này. Đổi kỳ ở góc trên để xem kỳ khác.</p>;
  const oSo = 'so py-2 pl-3 text-right';
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[640px] text-[13px]">
        <thead>
          <tr className="text-left text-[11px] uppercase tracking-wide text-slate-500">
            <th className="py-2 font-medium">{nhanDau}</th>
            {cot.map(([k, t]) => <th key={k} className="py-2 pl-3 text-right font-medium">{t}{k === 'gia_tri' && tienMotPhan ? ' (một phần)' : ''}</th>)}
          </tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((d) => (
            <tr key={d.id ?? 'trong'}>
              <td className={clsx('py-2', d.id == null && 'text-amber-700')}>{d.ten}</td>
              {cot.map(([k, , hien]) => <td key={k} className={clsx(oSo, k === 'qua_han' && d[k] > 0 && 'font-semibold text-rose-600')}>{hien(d[k])}</td>)}
            </tr>
          ))}
        </tbody>
        <tfoot>
          <tr className="border-t border-slate-200 font-semibold">
            <td className="py-2">Tổng</td>
            {cot.map(([k, , hien]) => <td key={k} className={oSo}>{hien(tong[k])}</td>)}
          </tr>
        </tfoot>
      </table>
    </div>
  );
}
