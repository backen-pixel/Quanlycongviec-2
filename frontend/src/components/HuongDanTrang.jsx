/**
 * Hướng dẫn sử dụng (nút "?" ở đầu trang). Hai tab:
 *  - Trang này: mô tả màn + "Cách dùng trang này" (các bước chung) + các việc làm được ngay ở đây, mỗi việc một danh sách bước.
 *  - Sổ tay: mọi trang mình mở được (lấy từ menu phân hệ, đã lọc quyền), bấm một trang đọc hướng dẫn của nó, "Mở trang này" để sang.
 * Nguồn: GET /api/huong-dan/trang (kho kien-thuc/huong-dan.json, cùng kho trợ lý AI dùng) — không gọi AI.
 * Mỗi việc giữ `nut` (mốc data-huong-dan trên giao diện) để sau này dựng tour chỉ vào nút thật.
 */
import { useEffect, useMemo, useState } from 'react';
import { createPortal } from 'react-dom';
import { useLocation, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, BookOpen, ChevronRight, ExternalLink, Search, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { usePhanHe } from '../lib/phanHe';
import { BaoLoi } from './HuyHieu';

const boDau = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase();
const goc = (p) => p.split('?')[0];

export default function HuongDanTrang({ dong, soTay = false }) {
  const { pathname } = useLocation();
  const dieuHuong = useNavigate();
  const { coQuyen, laQuanTriHst, congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  const { ds: dsPh } = usePhanHe();
  const [che, setChe] = useState(soTay ? 'so_tay' : 'trang');
  const [xem, setXem] = useState(pathname);   // trang đang đọc hướng dẫn (mặc định trang đang mở; chọn ở Sổ tay thì đổi)
  const p = goc(xem);
  const phan = dsModule?.find((m) => m.ma === p.match(/^\/modules\/([a-z_]+)/)?.[1]);   // tên phần cho tiêu đề, câu việc
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');

  useEffect(() => { setXem(pathname); }, [pathname]);
  useEffect(() => {
    setD(null); setLoi(''); setTim('');
    api.get('/huong-dan/trang', { params: { duong_dan: p, ...(phan && { ten: phan.ten }) } }).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [p, phan?.ten]);
  useEffect(() => {
    // bắt ở pha capture và chặn lan: Esc chỉ đóng hướng dẫn, không đóng luôn ngăn chi tiết thẻ phía sau (cũng nghe keydown ở document)
    const f = (e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } };
    document.addEventListener('keydown', f, true);
    return () => document.removeEventListener('keydown', f, true);
  }, [dong]);

  // việc cần quyền mình không có thì ẩn (quản trị hệ sinh thái thấy hết)
  const ds = useMemo(() => (d?.viec || []).filter((v) => !v.quyen || laQuanTriHst() || coQuyen(v.quyen))
    .filter((v) => !tim.trim() || boDau(`${v.viec} ${v.buoc.join(' ')}`).includes(boDau(tim.trim()))), [d, tim, coQuyen, laQuanTriHst]);
  // Sổ tay: các trang trên menu phân hệ (đã lọc quyền), bỏ mục "Sắp có" / nút không phải trang
  const soTayDs = useMemo(() => [{ ten: 'Chung', muc: [{ to: '/dashboard', nhan: 'Trang chủ (App Hub)' }] },
    ...dsPh.map((ph) => ({ ten: ph.ten, muc: ph.nhom.flatMap((n) => n.muc).filter((m, i, a) => m.to && !m.sapCo && a.findIndex((x) => x.to === m.to) === i) }))]
    .map((ph) => ({ ...ph, muc: ph.muc.filter((m) => !tim.trim() || boDau(`${ph.ten} ${m.nhan}`).includes(boDau(tim.trim()))) }))
    .filter((ph) => ph.muc.length), [dsPh, tim]);
  const cachDung = d?.man?.cach_dung || [];
  const khac = p !== pathname;   // đang đọc hướng dẫn trang khác (chọn từ Sổ tay)
  const tab = (k, t) => (
    <button type="button" role="tab" aria-selected={che === k} onClick={() => { setChe(k); setTim(''); if (k === 'trang') setXem(pathname); }}
      className={clsx('h-8 flex-1 rounded-lg px-3 text-[13px] font-semibold transition', che === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>);
  const oTim = (goiY) => (
    <label className="relative mb-3 block"><span className="sr-only">Tìm</span>
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder={goiY} className="o-nhap !h-9 pl-9 text-[13px]" /></label>);

  // Portal ra body + z-[60]: ngăn chi tiết thẻ (z-40) phủ cả đầu trang, hướng dẫn phải đè lên được
  return createPortal(
    <div className="fixed inset-0 z-[60] flex justify-end bg-navy-900/20" onMouseDown={(e) => { if (e.target === e.currentTarget) dong(); }}>
      <aside role="dialog" aria-modal="true" aria-label="Hướng dẫn sử dụng" data-huong-dan="huong-dan-trang"
        className="flex h-full w-full max-w-md flex-col bg-white shadow-xl">
        <div className="border-b border-slate-200 px-5 pb-3 pt-4">
          <div className="flex items-start gap-3">
            <BookOpen className="mt-0.5 size-5 shrink-0 text-accent-600" aria-hidden />
            <div className="min-w-0 flex-1">
              <h2 className="text-base font-semibold text-navy-900">{che === 'so_tay' ? 'Sổ tay hướng dẫn sử dụng'
                : phan && p === `/modules/${phan.ma}` ? phan.ten : d?.man?.ten || 'Hướng dẫn trang này'}</h2>
              {che === 'trang' && d?.man?.mo_ta && <p className="mt-1 line-clamp-4 text-[13px] leading-5 text-slate-600" title={d.man.mo_ta}>{d.man.mo_ta}</p>}
              {che === 'so_tay' && <p className="mt-1 text-[13px] leading-5 text-slate-600">Mọi trang bạn mở được. Bấm một trang để đọc cách dùng.</p>}
            </div>
            <button type="button" onClick={dong} aria-label="Đóng hướng dẫn" className="cham-rong relative rounded p-1.5 text-slate-500 hover:bg-slate-100"><X className="size-5" /></button>
          </div>
          <div className="mt-3 flex rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Hướng dẫn">{tab('trang', 'Trang này')}{tab('so_tay', 'Sổ tay')}</div>
        </div>

        {che === 'so_tay' ? (
          <div className="flex-1 overflow-y-auto px-5 py-4">
            {oTim('Tìm trang: hoá đơn, nghỉ phép, kế hoạch…')}
            {!soTayDs.length && <p className="text-[13px] text-slate-500">Không có trang nào khớp.</p>}
            {soTayDs.map((ph) => (
              <section key={ph.ten} className="mb-4">
                <h3 className="mb-1.5 text-xs font-semibold uppercase tracking-wide text-slate-500">{ph.ten}</h3>
                <ul className="divide-y divide-slate-100 rounded-lg border border-slate-200">
                  {ph.muc.map((m) => (
                    <li key={m.to}><button type="button" onClick={() => { setXem(m.to); setChe('trang'); setTim(''); }}
                      className={clsx('flex w-full items-center gap-2 px-3 py-2.5 text-left text-[13.5px] hover:bg-slate-50', goc(m.to) === pathname ? 'font-semibold text-accent-700' : 'text-navy-900')}>
                      <span className="min-w-0 flex-1 truncate">{m.nhan}</span>
                      {goc(m.to) === pathname && <span className="text-[11px] font-medium text-slate-500">đang mở</span>}
                      <ChevronRight className="size-4 shrink-0 text-slate-400" aria-hidden /></button></li>))}
                </ul>
              </section>))}
          </div>
        ) : (
          <div className="flex-1 overflow-y-auto px-5 py-4">
            {khac && (
              <div className="mb-3 flex items-center justify-between gap-2">
                <button type="button" onClick={() => setChe('so_tay')} className="flex items-center gap-1 text-[13px] font-semibold text-accent-700 hover:underline">
                  <ArrowLeft className="size-4" aria-hidden />Sổ tay</button>
                <button type="button" onClick={() => { dieuHuong(xem); dong(); }} className="nut nut-phu !h-8 text-[13px]">
                  <ExternalLink className="size-4" aria-hidden />Mở trang này</button>
              </div>)}
            <BaoLoi>{loi}</BaoLoi>
            {!d && !loi && <div className="space-y-2">{[1, 2, 3].map((i) => <div key={i} className="h-10 animate-pulse rounded-lg bg-slate-100" />)}</div>}
            {cachDung.length > 0 && (
              <section className="mb-5">
                <h3 className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">Cách dùng trang này</h3>
                <ol className="list-decimal space-y-1.5 rounded-lg bg-accent-50/50 py-3 pl-8 pr-3 text-[13px] leading-5 text-slate-700">
                  {cachDung.map((b, i) => <li key={i}>{b}</li>)}</ol>
              </section>)}
            {d && (d.viec.length > 0) && <h3 className="mb-2 text-xs font-semibold uppercase tracking-wide text-slate-500">Việc làm được ở đây</h3>}
            {d && (d.viec.length > 6) && oTim('Tìm việc: thu tiền, đổi ngày lắp…')}
            {d && !ds.length && (tim || !cachDung.length) && (
              <p className="text-[13px] text-slate-500">{tim ? 'Không có việc nào khớp.' : 'Trang này chưa có hướng dẫn từng bước.'} Hỏi trợ lý AI (nút chat góc dưới) bằng lời của bạn, ví dụ "làm … ở đâu".</p>)}
            <ul className="space-y-2">
              {ds.map((v) => (
                <li key={v.ma}>
                  <details className="group rounded-lg border border-slate-200 open:bg-slate-50/60" open={ds.length === 1}>
                    <summary className="flex cursor-pointer list-none items-start gap-2 px-3 py-2.5 text-[13.5px] font-semibold text-navy-900">
                      <ChevronRight className="mt-0.5 size-4 shrink-0 text-slate-400 transition group-open:rotate-90" aria-hidden />{v.viec}</summary>
                    <div className="px-3 pb-3 pl-9">
                      {v.menu && <p className="mb-2 text-xs text-slate-500">{v.menu}</p>}
                      <ol className="list-decimal space-y-1.5 pl-4 text-[13px] leading-5 text-slate-700">
                        {v.buoc.map((b, i) => <li key={i}>{b}</li>)}</ol>
                    </div>
                  </details>
                </li>))}
            </ul>
          </div>
        )}
      </aside>
    </div>,
    document.body
  );
}
