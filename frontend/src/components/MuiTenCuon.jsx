import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight } from 'lucide-react';

/** Hai mũi tên mép bảng (như QLCV1): rê chuột vào mép thì cuộn ngang, càng giữ càng nhanh; bấm thì nhích một cột (buoc px).
 *  Kéo thẻ qua mép cũng cuộn. Mũi tên dính giữa màn hình khi cột dài, ẩn khi đã tới đầu / cuối; ẩn trên điện thoại (vuốt).
 *  Dùng: bọc vùng cuộn bằng một khung `relative`, đặt <MuiTenCuon cuonRef={ref} /> trong khung, ref gắn vào phần tử overflow-x-auto.
 *  Dùng ở Kanban, Hạn sắp tới, Dự án (xem Hạn), Kế hoạch sản xuất, Quản lý phát sinh (xem Hạn), Điều phối lắp. */
export default function MuiTenCuon({ cuonRef, buoc: buocCot = 312 }) {
  const [coThe, setCoThe] = useState({ trai: false, phai: false });
  const chay = useRef({ huong: 0, luc: 0, raf: 0 });
  useEffect(() => {
    const el = cuonRef.current;
    if (!el) return undefined;
    const do_ = () => setCoThe({ trai: el.scrollLeft > 1, phai: el.scrollLeft < el.scrollWidth - el.clientWidth - 1 });
    do_();
    el.addEventListener('scroll', do_, { passive: true });
    const ro = new ResizeObserver(do_); ro.observe(el);
    if (el.firstElementChild) ro.observe(el.firstElementChild);
    return () => { el.removeEventListener('scroll', do_); ro.disconnect(); cancelAnimationFrame(chay.current.raf); };
  }, [cuonRef]);
  const dung = () => { cancelAnimationFrame(chay.current.raf); chay.current.huong = 0; };
  const bat = (huong) => {
    const c = chay.current;
    if (c.huong === huong) return;
    dung(); c.huong = huong; c.luc = performance.now();
    const giam = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    const buoc = () => {
      const el = cuonRef.current;
      if (!el || !c.huong) return;
      const r = giam ? 1 : Math.min(1, (performance.now() - c.luc) / 900) ** 2;   // tăng tốc dần trong 0,9 giây
      const truoc = el.scrollLeft;
      el.scrollLeft += c.huong * (3 + r * 9);
      if (el.scrollLeft !== truoc) c.raf = requestAnimationFrame(buoc); else c.huong = 0;
    };
    c.raf = requestAnimationFrame(buoc);
  };
  const nut = (huong, hien, Icon, nhan) => hien && (
    <button type="button" aria-label={nhan} title={nhan}
      onClick={() => cuonRef.current?.scrollBy({ left: huong * buocCot, behavior: 'smooth' })}
      onMouseEnter={() => bat(huong)} onMouseLeave={dung} onDragEnter={() => bat(huong)} onDragOver={(e) => { e.preventDefault(); bat(huong); }}
      // kéo từ mép vào hình tròn mũi tên cũng phát dragleave — chỉ dừng khi ra hẳn khỏi vùng mép
      onDragLeave={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) dung(); }} onDrop={dung}
      // dải 64px chỉ để giữ chỗ: pointer-events-none để thẻ / nút bút chì ở cột sát mép vẫn bấm được; chỉ vòng tròn nhận chuột và kéo thả
      className={clsx('group pointer-events-none absolute bottom-3 top-0 z-20 hidden w-16 flex-col items-center sm:flex', huong < 0 ? 'left-0' : 'right-0')}>
      <span className={clsx('pointer-events-auto sticky top-1/2 -mt-7 flex size-14 items-center justify-center rounded-full bg-white/90 text-slate-500 opacity-60 shadow-md ring-1 ring-slate-200 transition',
        'group-hover:scale-110 group-hover:bg-white group-hover:text-slate-800 group-hover:opacity-100 group-focus-visible:opacity-100')}>
        <Icon className="size-9" strokeWidth={2.5} aria-hidden /></span>
    </button>);
  return <>{nut(-1, coThe.trai, ChevronLeft, 'Cuộn sang trái')}{nut(1, coThe.phai, ChevronRight, 'Cuộn sang phải')}</>;
}
