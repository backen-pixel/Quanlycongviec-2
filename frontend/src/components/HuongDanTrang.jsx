/**
 * Hướng dẫn trang này (nút "?" ở đầu trang): mô tả màn đang mở + các việc làm được ngay ở đây, mỗi việc một danh sách bước.
 * Nguồn: GET /api/huong-dan/trang (kho kien-thuc/huong-dan.json, cùng kho trợ lý AI dùng) — không gọi AI.
 * Hiện chỉ là chữ. Mỗi việc giữ `nut` (mốc data-huong-dan trên giao diện) để sau này dựng tour chỉ vào nút thật.
 */
import { useEffect, useMemo, useState } from 'react';
import { createPortal } from 'react-dom';
import { useLocation } from 'react-router-dom';
import { BookOpen, ChevronRight, Search, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { BaoLoi } from './HuyHieu';

const boDau = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase();

export default function HuongDanTrang({ dong }) {
  const { pathname } = useLocation();
  const { coQuyen, laQuanTriHst, congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  const phan = dsModule?.find((m) => m.ma === pathname.match(/^\/modules\/([a-z_]+)/)?.[1]);   // tên phần đang mở cho tiêu đề, câu việc
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');

  useEffect(() => {
    setD(null); setLoi(''); setTim('');
    api.get('/huong-dan/trang', { params: { duong_dan: pathname, ...(phan && { ten: phan.ten }) } }).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [pathname, phan?.ten]);
  useEffect(() => {
    // bắt ở pha capture và chặn lan: Esc chỉ đóng hướng dẫn, không đóng luôn ngăn chi tiết thẻ phía sau (cũng nghe keydown ở document)
    const f = (e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } };
    document.addEventListener('keydown', f, true);
    return () => document.removeEventListener('keydown', f, true);
  }, [dong]);

  // việc cần quyền mình không có thì ẩn (quản trị hệ sinh thái thấy hết)
  const ds = useMemo(() => (d?.viec || []).filter((v) => !v.quyen || laQuanTriHst() || coQuyen(v.quyen))
    .filter((v) => !tim.trim() || boDau(`${v.viec} ${v.buoc.join(' ')}`).includes(boDau(tim.trim()))), [d, tim, coQuyen, laQuanTriHst]);

  // Portal ra body + z-[60]: ngăn chi tiết thẻ (z-40) phủ cả đầu trang, hướng dẫn phải đè lên được
  return createPortal(
    <div className="fixed inset-0 z-[60] flex justify-end bg-navy-900/20" onMouseDown={(e) => { if (e.target === e.currentTarget) dong(); }}>
      <aside role="dialog" aria-modal="true" aria-label="Hướng dẫn trang này" data-huong-dan="huong-dan-trang"
        className="flex h-full w-full max-w-md flex-col bg-white shadow-xl">
        <div className="flex items-start gap-3 border-b border-slate-200 px-5 py-4">
          <BookOpen className="mt-0.5 size-5 shrink-0 text-accent-600" aria-hidden />
          <div className="min-w-0 flex-1">
            <h2 className="text-base font-semibold text-navy-900">{phan && pathname === `/modules/${phan.ma}` ? phan.ten : d?.man?.ten || 'Hướng dẫn trang này'}</h2>
            {d?.man?.mo_ta && <p className="mt-1 text-[13px] leading-5 text-slate-600">{d.man.mo_ta}</p>}
          </div>
          <button type="button" onClick={dong} aria-label="Đóng hướng dẫn" className="rounded p-1.5 text-slate-500 hover:bg-slate-100"><X className="size-5" /></button>
        </div>
        <div className="flex-1 overflow-y-auto px-5 py-4">
          <BaoLoi>{loi}</BaoLoi>
          {!d && !loi && <div className="space-y-2">{[1, 2, 3].map((i) => <div key={i} className="h-10 animate-pulse rounded-lg bg-slate-100" />)}</div>}
          {d && (d.viec.length > 6) && (
            <label className="relative mb-3 block"><span className="sr-only">Tìm việc trong trang</span>
              <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
              <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm việc: thu tiền, đổi ngày lắp…" className="o-nhap !h-9 pl-9 text-[13px]" /></label>)}
          {d && !ds.length && (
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
      </aside>
    </div>,
    document.body
  );
}
