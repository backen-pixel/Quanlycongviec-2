import clsx from 'clsx';
import { ChevronLeft, ChevronRight, ChevronsLeft, ChevronsRight } from 'lucide-react';

/** Số trang hiển thị: 1 … 4 5 [6] 7 8 … 20 */
function cacTrang(hien, tong) {
  if (tong <= 7) return Array.from({ length: tong }, (_, i) => i + 1);
  const s = new Set([1, tong, hien - 1, hien, hien + 1].filter((x) => x >= 1 && x <= tong));
  const ds = [...s].sort((a, b) => a - b);
  return ds.flatMap((x, i) => (i && x - ds[i - 1] > 1 ? ['…', x] : [x]));
}

export default function PhanTrang({ trang, tong, soDong, doiTrang, doiSoDong, nhan = 'bản ghi' }) {
  const soTrang = Math.max(1, Math.ceil(tong / soDong));
  const nut = 'flex size-9 max-md:size-10 items-center justify-center rounded text-[13px] font-semibold disabled:opacity-30';
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 border-t border-slate-200 px-4 py-3 text-[13px]">
      <div className="flex flex-wrap items-center gap-3 text-slate-500">
        {doiSoDong && (
          <label className="flex items-center gap-2">Hiển thị
            <select value={soDong} onChange={(e) => doiSoDong(Number(e.target.value))} className="o-nhap !h-8 !w-20 max-md:!h-10">
              {[10, 20, 50, 100].map((n) => <option key={n} value={n}>{n}</option>)}
            </select>hàng mỗi trang</label>
        )}
        <span className="so">Hiển thị <b className="text-navy-900">{tong ? (trang - 1) * soDong + 1 : 0}–{Math.min(trang * soDong, tong)}</b> trong tổng số <b className="text-navy-900">{tong}</b> {nhan}</span>
      </div>
      {soTrang > 1 && (
        <nav className="flex items-center gap-1" aria-label="Phân trang">
          <button className={nut} disabled={trang <= 1} onClick={() => doiTrang(1)} aria-label="Trang đầu"><ChevronsLeft className="size-4" /></button>
          <button className={nut} disabled={trang <= 1} onClick={() => doiTrang(trang - 1)} aria-label="Trang trước"><ChevronLeft className="size-4" /></button>
          {cacTrang(trang, soTrang).map((x, i) => (x === '…' ? <span key={`c${i}`} className="px-1 text-slate-400">…</span> : (
            <button key={x} onClick={() => doiTrang(x)} aria-current={x === trang ? 'page' : undefined}
              className={clsx(nut, x === trang ? 'bg-accent-600 text-white' : 'hover:bg-slate-100')}>{x}</button>
          )))}
          <button className={nut} disabled={trang >= soTrang} onClick={() => doiTrang(trang + 1)} aria-label="Trang sau"><ChevronRight className="size-4" /></button>
          <button className={nut} disabled={trang >= soTrang} onClick={() => doiTrang(soTrang)} aria-label="Trang cuối"><ChevronsRight className="size-4" /></button>
        </nav>
      )}
    </div>
  );
}
