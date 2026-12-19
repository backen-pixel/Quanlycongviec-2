import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { X } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { TRANG_THAI, VAI_TRO, ngayVN } from '../lib/dinhDang';

const goc = 'inline-flex items-center gap-1.5 rounded-full border px-2 py-0.5 text-[11px] font-semibold whitespace-nowrap';

export function HuyHieuTrangThai({ trangThai, ngayNghi }) {
  const t = TRANG_THAI[trangThai] || TRANG_THAI.chinh_thuc;
  return (
    <span className={clsx(goc, t.mau)}>
      <span className="size-1.5 rounded-full bg-current" aria-hidden />
      {t.nhan}{trangThai === 'nghi_viec' && ngayNghi ? ` ${ngayVN(ngayNghi)}` : ''}
    </span>
  );
}

/** Vai trò có thể là vai tự tạo của HST → lấy tên từ danh sách vai trò đã nạp. */
export function HuyHieuVaiTro({ vaiTro }) {
  const { tenVaiTro } = useAuth();
  const mau = VAI_TRO[vaiTro]?.mau || 'bg-violet-50 text-violet-700 border-violet-200';
  return <span className={clsx(goc, mau)}>{tenVaiTro(vaiTro)}</span>;
}

/** Huy hiệu mềm theo DESIGN.md: xanh / vàng / đỏ / xám. */
export function Nhan({ mau = 'xam', children, tron }) {
  const M = {
    xanh: 'bg-[#ecfdf5] text-[#065f46] border-[#a7f3d0]', vang: 'bg-[#fffbeb] text-[#92400e] border-[#fde68a]',
    do: 'bg-[#fef2f2] text-[#991b1b] border-[#fecaca]', xam: 'bg-slate-100 text-slate-600 border-slate-200',
    lam: 'bg-accent-50 text-accent-700 border-blue-200', den: 'bg-navy-900 text-white border-navy-900',
  };
  return <span className={clsx(goc, !tron && 'rounded-md', M[mau])}>{children}</span>;
}

const CO = { ti: 'size-6 text-[10px] rounded-full', nho: 'size-9 text-xs rounded-full', vua: 'size-14 text-lg rounded-full', lon: 'size-28 text-4xl rounded-2xl ring-4 ring-white' };
// mỗi người một màu, cố định theo chữ cái — dễ nhận ra trong danh sách dài
const MAU_AVATAR = ['from-sky-500 to-blue-600', 'from-violet-500 to-indigo-600', 'from-emerald-500 to-teal-600', 'from-amber-400 to-orange-500',
  'from-rose-500 to-pink-600', 'from-cyan-500 to-sky-600', 'from-fuchsia-500 to-purple-600', 'from-lime-500 to-emerald-600'];

export function ChuCai({ chu, co = 'nho', toi }) {
  const i = [...(chu || '?')].reduce((a, c) => a + c.charCodeAt(0), 0) % MAU_AVATAR.length;
  return (
    <span className={clsx('inline-flex shrink-0 items-center justify-center bg-gradient-to-br font-semibold text-white shadow-sm',
      toi ? 'from-navy-800 via-[#1e3a8a] to-cham-600' : MAU_AVATAR[i], CO[co])} aria-hidden>
      {chu}
    </span>
  );
}

/** Tiêu đề trang: breadcrumb + H1 + nút bên phải (DESIGN.md: tracking -0.02em). */
export function DauTrang({ duong = [], tieuDe, phu, children }) {
  return (
    <div className="mb-6 flex flex-wrap items-end gap-4">
      {/* basis: chỗ chật thì nút xuống dòng, tiêu đề không bị bóp từng chữ */}
      <div className="min-w-0 flex-1 basis-[22rem]">
        {duong.length > 0 && (
          <nav aria-label="Vị trí" className="mb-2 flex flex-wrap items-center gap-1.5 text-[12.5px] text-slate-500">
            {duong.map((d, i) => (
              <span key={d} className={clsx('flex items-center gap-1.5', i === duong.length - 1 && 'font-medium text-accent-600')}>
                {i > 0 && <span aria-hidden>›</span>}{d}
              </span>
            ))}
          </nav>
        )}
        {tieuDe && <h1 className="flex flex-wrap items-center gap-3 text-[30px] leading-9 font-bold tracking-[-0.02em]">{tieuDe}{phu}</h1>}
        {tieuDe && <span className="mt-2 block h-1 w-14 rounded-full bg-gradient-to-r from-accent-600 to-cham-500" aria-hidden />}
      </div>
      {children && <div className="flex min-w-0 max-w-full flex-wrap gap-2">{children}</div>}
    </div>
  );
}

const TONG = {
  lam: ['from-accent-600 to-cham-500', 'bg-accent-600/10', 'text-accent-700'],
  tim: ['from-violet-500 to-fuchsia-500', 'bg-violet-500/10', 'text-violet-700'],
  xanh: ['from-emerald-500 to-teal-500', 'bg-emerald-500/10', 'text-emerald-700'],
  vang: ['from-amber-400 to-orange-500', 'bg-amber-500/10', 'text-amber-700'],
  do: ['from-rose-500 to-pink-500', 'bg-rose-500/10', 'text-rose-700'],
  xam: ['from-slate-500 to-slate-700', 'bg-slate-500/10', 'text-slate-600'],
};

// Số đếm từ 0 lên trong ~0,7 giây khi thẻ hiện / số đổi. Không phải số (—, chuỗi) hoặc máy bật giảm chuyển động → hiện ngay.
function useDemLen(dich) {
  const [v, setV] = useState(typeof dich === 'number' ? 0 : dich);
  useEffect(() => {
    if (typeof dich !== 'number' || window.matchMedia('(prefers-reduced-motion: reduce)').matches) { setV(dich); return undefined; }
    let raf; const t0 = performance.now();
    const buoc = (t) => {
      const p = Math.min(1, (t - t0) / 700);
      setV(p < 1 ? Math.round(dich * (1 - (1 - p) ** 3)) : dich); // khung cuối gán đúng số thật (kể cả số lẻ 13,5)
      if (p < 1) raf = requestAnimationFrame(buoc);
    };
    raf = requestAnimationFrame(buoc);
    // tab bị ẩn thì requestAnimationFrame không chạy → hẹn giờ dự phòng luôn gán số thật
    const het = setTimeout(() => { cancelAnimationFrame(raf); setV(dich); }, 750);
    return () => { cancelAnimationFrame(raf); clearTimeout(het); };
  }, [dich]);
  return v;
}

/** Thẻ KPI: nhãn in hoa, số lớn, ô biểu tượng gradient theo tông + quầng màu ở góc. */
export function TheSo({ nhan, so, donVi, icon: Icon, tong = 'lam', phu, phuMau }) {
  const [grad, quang, chu] = TONG[tong] || TONG.lam;
  const demLen = useDemLen(so);
  return (
    <div className="the the-noi relative flex items-start justify-between gap-3 overflow-hidden p-4 sm:p-5">
      <span className={clsx('pointer-events-none absolute -right-8 -top-8 size-28 rounded-full blur-2xl', quang)} aria-hidden />
      <div className="relative min-w-0">
        <div className="nhan-nho">{nhan}</div>
        <div className="mt-2 flex items-baseline gap-1.5">
          <span className="so text-[28px] font-bold leading-8 tracking-[-0.02em] sm:text-[32px]">{demLen ?? '—'}</span>
          {donVi && <span className="text-[13px] text-slate-500">{donVi}</span>}
        </div>
        {phu && <div className={clsx('mt-1.5 text-xs font-semibold', phuMau || chu)}>{phu}</div>}
      </div>
      {Icon && <span className={clsx('relative hidden size-12 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br text-white shadow-lg sm:flex', grad)}><Icon className="size-5" aria-hidden /></span>}
    </div>
  );
}

// Hộp thoại đang mở, mở sau ở cuối: Esc chỉ đóng hộp TRÊN CÙNG (hộp mở từ trong ngăn thẻ không đóng luôn ngăn thẻ).
const nganHop = [];

/** Hộp thoại theo DESIGN.md §Modal: bo 8px, đầu/chân ngăn bằng viền, nền mờ 40% + blur. Đóng bằng Esc, nút X, bấm nền (docs/05 mục 13). */
export function HopThoai({ tieuDe, moTa, dong, children, chan, rong = 'max-w-lg' }) {
  const dongRef = useRef(dong);
  dongRef.current = dong;
  useEffect(() => {
    const toi = {};
    nganHop.push(toi);
    // bắt ở pha capture của window: chạy trước Esc của ngăn thẻ / Bộ lọc (nghe ở window), rồi chặn không cho lan tiếp
    const f = (e) => {
      if (e.key !== 'Escape' || nganHop.at(-1) !== toi || !dongRef.current) return;
      e.stopPropagation(); dongRef.current();
    };
    window.addEventListener('keydown', f, true);
    return () => { window.removeEventListener('keydown', f, true); nganHop.splice(nganHop.indexOf(toi), 1); };
  }, []);
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true" aria-label={tieuDe}>
      <div className="hien-mo absolute inset-0 bg-navy-900/40 backdrop-blur-[4px]" onClick={dong} />
      <div className={clsx('hop-vao relative flex max-h-[90vh] w-full flex-col rounded-2xl bg-white shadow-[0_20px_25px_-5px_rgba(15,23,42,.1)]', rong)}>
        <div className="flex items-start gap-3 border-b border-slate-200 px-6 py-4">
          <div className="min-w-0 flex-1">
            <h2 className="text-lg font-semibold">{tieuDe}</h2>
            {moTa && <p className="mt-0.5 text-[13px] text-slate-500">{moTa}</p>}
          </div>
          {dong && <button type="button" onClick={dong} aria-label="Đóng" title="Đóng (Esc)"
            className="cham-rong relative -mr-2 shrink-0 rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 hover:text-slate-800"><X className="size-5" aria-hidden /></button>}
        </div>
        <div className="min-h-0 flex-1 overflow-y-auto px-6 py-5">{children}</div>
        {chan && <div className="flex justify-end gap-2 border-t border-slate-200 px-6 py-4">{chan}</div>}
      </div>
    </div>
  );
}

/** thuLai: có thì thêm nút "Tải lại" (lỗi tải dữ liệu); không có thì như cũ (lỗi thao tác). */
export function BaoLoi({ children, thuLai }) {
  if (!children) return null;
  if (!thuLai) return <p role="alert" className="rounded border border-[#fecaca] bg-[#fef2f2] px-3 py-2.5 text-[13px] text-[#991b1b]">{children}</p>;
  return (
    <div role="alert" className="flex flex-wrap items-center justify-between gap-2 rounded border border-[#fecaca] bg-[#fef2f2] px-3 py-2 text-[13px] text-[#991b1b]">
      <span>{children}</span>
      <button type="button" onClick={thuLai} className="rounded bg-white px-3 py-1 font-semibold ring-1 ring-[#fecaca] hover:bg-[#fee2e2]">Tải lại</button>
    </div>
  );
}
