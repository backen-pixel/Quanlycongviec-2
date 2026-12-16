/**
 * Hai kiểu xem gom nhóm của trang Dự án (284, docs/22 P1) — chỉ xem, không kéo thả (chuyển cột vẫn làm ở thẻ của từng phần):
 *   KanbanChang: bảy cột theo hành trình (287): Chờ bàn giao → Chờ xưởng nhận → Đang sản xuất → Chờ giao → Giao, lắp → Chờ thu tiền → Xong; cuộn ngang khi chật.
 *   XemHan: nhóm theo hạn đang chạy — Quá hạn / Hôm nay / Tuần này / Tuần sau / Sau đó / Chưa có hạn; chỉ dự án đang chạy.
 */
import clsx from 'clsx';
import { homNay } from '../../lib/dinhDang';
import { CHANG7, NHOM_HAN, chang7Cua, dangChay, gomNhom, nhomHan } from '../../lib/duAn';
import { TheDuAn } from './TheDuAn';

const DAU = 'mb-2 flex items-center gap-2 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500';

export function KanbanChang({ ds }) {
  return (
    <ol className="flex gap-3 overflow-x-auto pb-2">
      {gomNhom(ds, CHANG7, chang7Cua).map(([ma, ten, cac]) => (
        <li key={ma} className="w-60 shrink-0 rounded-xl bg-slate-50 p-2 2xl:w-auto 2xl:flex-1 2xl:shrink" aria-label={`${ten}: ${cac.length} dự án`}>
          <div className={DAU}>{ten}<span className="so rounded-full bg-white px-1.5 text-slate-600">{cac.length}</span></div>
          <div className="space-y-1.5">
            {cac.map((p) => <TheDuAn key={p.id} p={p} />)}
            {!cac.length && <p className="px-1 py-2 text-[13px] text-slate-500">Không có dự án</p>}
          </div>
        </li>))}
    </ol>
  );
}

export function XemHan({ ds }) {
  const nay = homNay();
  const chay = ds.filter(dangChay).sort((a, b) => (a.han_dang_chay || '').localeCompare(b.han_dang_chay || ''));
  if (!chay.length) return <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án đang chạy nào khớp bộ lọc.</p>;
  return (
    <div className="space-y-5">
      {gomNhom(chay, NHOM_HAN, (p) => nhomHan(p.han_dang_chay, nay)).filter(([, , cac]) => cac.length).map(([ma, ten, cac]) => (
        <section key={ma} aria-label={`${ten}: ${cac.length} dự án`}>
          <h2 className={clsx(DAU, ma === 'qua' && '!text-rose-700')}>{ten}<span className="so rounded-full bg-slate-100 px-1.5 text-slate-600">{cac.length}</span></h2>
          <div className="grid gap-2 sm:grid-cols-2 xl:grid-cols-3">{cac.map((p) => <TheDuAn key={p.id} p={p} />)}</div>
        </section>))}
    </div>
  );
}
