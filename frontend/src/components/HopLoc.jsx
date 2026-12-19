import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { GripHorizontal, RotateCcw, SlidersHorizontal, X } from 'lucide-react';

const doc = (k) => { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } };
const ghi = (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch { /* chế độ riêng tư */ } };

/**
 * QUY TẮC GIAO DIỆN: bộ lọc luôn thu gọn thành một nút; mở ra là hộp thoại KÉO ĐƯỢC (nắm thanh tiêu đề).
 * Hộp không che kín trang (không nền mờ) để kết quả cập nhật ngay khi đổi lọc; nhớ vị trí theo `khoa`.
 * Bộ lọc đang áp dụng hiện thành chip cạnh nút (props `chip`: [{ khoa, nhan, bo }]) để biết đang lọc gì khi hộp đóng.
 */
export default function HopLoc({ khoa, tieuDe = 'Bộ lọc', chip = [], onXoa, children, rong = 340 }) {
  const [mo, setMo] = useState(false);
  const [vt, setVt] = useState(null);           // { x, y } trên màn hình
  const nut = useRef(null); const hop = useRef(null); const keo = useRef(null); const moi = useRef(null);

  // giữ CẢ hộp trong màn hình (trước chỉ giữ 120px đầu: nút Xong rơi dưới đáy màn điện thoại);
  // điện thoại chừa thêm thanh nút đáy 64px. Hộp cao hơn chỗ trống thì dính trên cùng, cuộn trong hộp (max-h).
  const kep = (x, y) => {
    const w = hop.current?.offsetWidth || rong; const h = hop.current?.offsetHeight || 200;
    const day = window.innerWidth < 768 ? 72 : 8;
    return { x: Math.min(Math.max(8, x), window.innerWidth - w - 8), y: Math.max(8, Math.min(y, window.innerHeight - h - day)) };
  };
  // vị trí mở: lần kéo trước (nếu còn hợp lệ), không thì ngay dưới nút
  useLayoutEffect(() => {
    if (!mo) return;
    const cu = doc(`hop-loc.${khoa}`);
    if (cu) { setVt(kep(cu.x, cu.y)); return; }
    const r = nut.current.getBoundingClientRect();
    setVt(kep(r.left, r.bottom + 8));
  }, [mo]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => e.key === 'Escape' && setMo(false);
    const g = () => setVt((v) => (v ? kep(v.x, v.y) : v));
    // đổi tab trong hộp làm hộp cao lên → kẹp lại cho khỏi tràn đáy
    const ro = new ResizeObserver(g); if (hop.current) ro.observe(hop.current);
    window.addEventListener('keydown', f); window.addEventListener('resize', g);
    return () => { ro.disconnect(); window.removeEventListener('keydown', f); window.removeEventListener('resize', g); };
  }, [mo]); // eslint-disable-line react-hooks/exhaustive-deps

  const batDauKeo = (e) => {
    if (e.button !== 0 || e.target.closest('button')) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    keo.current = { dx: e.clientX - vt.x, dy: e.clientY - vt.y };
  };
  // vị trí mới nhất giữ trong ref: lúc thả chuột, state có thể chưa kịp cập nhật
  const dangKeo = (e) => { if (keo.current) { moi.current = kep(e.clientX - keo.current.dx, e.clientY - keo.current.dy); setVt(moi.current); } };
  const thaKeo = () => { if (keo.current) { keo.current = null; if (moi.current) ghi(`hop-loc.${khoa}`, moi.current); } };
  // bàn phím: mũi tên trên thanh tiêu đề dời hộp (người không dùng chuột)
  const phim = (e) => {
    const b = e.shiftKey ? 40 : 10; const d = { ArrowLeft: [-b, 0], ArrowRight: [b, 0], ArrowUp: [0, -b], ArrowDown: [0, b] }[e.key];
    if (!d) return; e.preventDefault(); const m = kep(vt.x + d[0], vt.y + d[1]); setVt(m); ghi(`hop-loc.${khoa}`, m);
  };

  return (
    <>
      <div className="flex flex-wrap items-center gap-2">
        <button ref={nut} type="button" onClick={() => setMo(!mo)} aria-expanded={mo} aria-haspopup="dialog"
          className={clsx('nut nut-phu !h-9 !px-3', chip.length && '!border-accent-600 !text-accent-700')}>
          <SlidersHorizontal className="size-4" aria-hidden />{tieuDe}
          {chip.length > 0 && <span className="so rounded-full bg-accent-600 px-1.5 text-[11px] font-bold text-white">{chip.length}</span>}
        </button>
        {chip.map((c) => (
          <button key={c.khoa} type="button" onClick={c.bo} className="flex items-center gap-1 rounded-full bg-accent-50 px-2.5 py-1 text-[12.5px] font-medium text-navy-800 hover:bg-blue-100" aria-label={`Bỏ lọc ${c.nhan}`}>
            {c.nhan}<X className="size-3.5" aria-hidden /></button>))}
        {chip.length > 1 && onXoa && <button type="button" onClick={onXoa} className="flex items-center gap-1 text-[12.5px] font-semibold text-accent-600 hover:underline"><RotateCcw className="size-3.5" aria-hidden />Xoá tất cả</button>}
      </div>

      {mo && (
        <div ref={hop} role="dialog" aria-label={tieuDe} style={{ left: vt?.x ?? -9999, top: vt?.y ?? -9999, width: `min(${rong}px, calc(100vw - 16px))` }}
          className="fixed z-40 flex max-h-[calc(100vh-16px)] flex-col rounded-xl max-md:max-h-[calc(100vh-80px)] border border-slate-200 bg-white shadow-[0_18px_40px_-12px_rgba(15,23,42,.35)]">
          <div onPointerDown={batDauKeo} onPointerMove={dangKeo} onPointerUp={thaKeo} onPointerCancel={thaKeo} onKeyDown={phim} tabIndex={0}
            aria-label={`${tieuDe} — kéo hoặc dùng phím mũi tên để di chuyển`}
            className="flex cursor-move touch-none select-none items-center gap-2 rounded-t-xl border-b border-slate-100 bg-slate-50 px-3 py-2 focus:outline-none focus-visible:ring-2 focus-visible:ring-accent-600">
            <GripHorizontal className="size-4 text-slate-400" aria-hidden />
            <span className="flex-1 text-[13.5px] font-semibold">{tieuDe}</span>
            <button type="button" onClick={() => setMo(false)} className="cham-rong relative rounded p-1 text-slate-500 hover:bg-slate-200" aria-label="Đóng bộ lọc"><X className="size-4" /></button>
          </div>
          <div className="min-h-0 flex-1 space-y-3 overflow-y-auto p-3">{children}</div>
          <div className="flex items-center justify-between gap-2 border-t border-slate-100 px-3 py-2">
            {onXoa ? <button type="button" onClick={onXoa} disabled={!chip.length} className="cham-rong relative flex items-center gap-1 text-[12.5px] font-semibold text-accent-600 hover:underline disabled:text-slate-300 disabled:no-underline"><RotateCcw className="size-3.5" aria-hidden />Xoá bộ lọc</button> : <span />}
            <button type="button" onClick={() => setMo(false)} className="nut nut-chinh !h-8 !px-4 max-md:!h-10">Xong</button>
          </div>
        </div>
      )}
    </>
  );
}
