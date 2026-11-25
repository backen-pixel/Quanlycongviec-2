import clsx from 'clsx';
import { Download } from 'lucide-react';
import { tienGon } from '../../../lib/module';
import { chuCaiDau } from '../../../lib/dinhDang';
import { ChuCai, Nhan } from '../../HuyHieu';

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

/**
 * Tạo CSV (BOM UTF-8, dấu phẩy, bọc "" khi cần) từ bảng đang xem và tải về ngay tại trình duyệt.
 * `cot` = [[khoá | (dòng) => giá trị, nhãn]] (mặc định cột bảng nhóm); cột đầu = `ten(dòng)`; có `tong` thì thêm dòng Tổng.
 */
export function xuatCsv({ tenFile, nhanDau, ds, tong, xemTien, cot = cotBang(xemTien), ten = (d) => d.ten }) {
  const o = (v) => { const s = v == null ? '' : String(v); return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; };
  const gt = (d, k) => (typeof k === 'function' ? k(d) : d[k]) ?? '';
  const dong = [[nhanDau, ...cot.map(([, t]) => t)], ...ds.map((d) => [ten(d), ...cot.map(([k]) => gt(d, k))]),
    ...(tong ? [['Tổng', ...cot.map(([k]) => gt(tong, k))]] : [])];
  const url = URL.createObjectURL(new Blob([`﻿${dong.map((r) => r.map(o).join(',')).join('\r\n')}`], { type: 'text/csv;charset=utf-8' }));
  Object.assign(document.createElement('a'), { href: url, download: tenFile }).click();
  URL.revokeObjectURL(url);
}

/** Nút "Xuất CSV" nhỏ đặt ở góc khối báo cáo. */
export function NutCsv({ onClick, disabled }) {
  return (
    <button type="button" disabled={disabled} onClick={onClick} className="nut nut-phu !h-9">
      <Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
  );
}

/** Bảng theo người / khu vực / nguồn (bản vẽ 05): đầu bảng nền nhạt, số căn phải, quá hạn thành huy hiệu, dòng tổng nền nhạt; thứ tự do API (chốt giảm dần). */
export default function BangNhom({ nhanDau, ds, tong, xemTien, tienMotPhan, avatar }) {
  const cot = cotBang(xemTien);
  if (!ds.length) return <p className="py-10 text-center text-[13px] text-slate-500">Chưa có thẻ nào trong kỳ này. Đổi kỳ ở góc trên để xem kỳ khác.</p>;
  const oSo = 'so px-3 py-3 text-right';
  const o = (k, v, hien) => {
    if (k === 'qua_han' && v > 0) return <Nhan mau="do">{v}</Nhan>;
    if (k === 'gia_tri' && v) return <span className="font-semibold text-emerald-700">{hien(v)}</span>;
    return hien(v);
  };
  return (
    <div className="overflow-x-auto">
      <table className="w-full min-w-[640px] text-[13px]">
        <thead>
          <tr className="bg-slate-50 text-left">
            <th className="nhan-nho rounded-l-lg px-3 py-3">{nhanDau}</th>
            {cot.map(([k, t], i) => <th key={k} className={clsx('nhan-nho px-3 py-3 text-right', i === cot.length - 1 && 'rounded-r-lg')}>{t}{k === 'gia_tri' && tienMotPhan ? ' (một phần)' : ''}</th>)}
          </tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((d) => (
            <tr key={d.id ?? 'trong'}>
              <td className={clsx('px-3 py-3 font-medium', d.id == null && 'text-amber-700')}>
                <span className="flex items-center gap-2.5">{avatar && d.id != null && <ChuCai chu={chuCaiDau(d.ten)} co="ti" />}{d.ten}</span></td>
              {cot.map(([k, , hien]) => <td key={k} className={oSo}>{o(k, d[k], hien)}</td>)}
            </tr>
          ))}
        </tbody>
        <tfoot>
          <tr className="bg-slate-50 font-semibold">
            <td className="rounded-l-lg px-3 py-3">Tổng cộng</td>
            {cot.map(([k, , hien], i) => <td key={k} className={clsx(oSo, i === cot.length - 1 && 'rounded-r-lg', k === 'qua_han' && tong[k] > 0 && 'text-rose-600')}>{hien(tong[k])}</td>)}
          </tr>
        </tfoot>
      </table>
    </div>
  );
}
