/**
 * A1 — Dải hành trình của trang Tổng quan dự án (287, docs/23): bảy chặng nối nhau, mỗi chặng số dự án + số trễ.
 * Bấm một chặng = lọc danh sách bên dưới (bấm lại để bỏ). Chặng cuối chỉ đếm dự án xong trong tháng này. Điện thoại: cuộn ngang trong khung.
 */
import { Fragment } from 'react';
import clsx from 'clsx';
import { ChevronRight } from 'lucide-react';
import { CHANG7 } from '../../lib/duAn';

export default function DaiHanhTrinh({ dem, chon, onChon }) {
  return (
    <nav aria-label="Hành trình dự án" className="the mb-4 overflow-x-auto p-2">
      <ol className="flex min-w-max items-center gap-1">
        {CHANG7.map(([ma, ten], i) => {
          const d = dem[ma]; const nhan = ma === 'xong' ? 'Xong tháng này' : ten;
          return (
            <Fragment key={ma}>
              {i > 0 && <li aria-hidden className="text-slate-300"><ChevronRight className="size-4" /></li>}
              <li className="flex-1">
                <button type="button" aria-pressed={chon === ma} onClick={() => onChon(chon === ma ? '' : ma)} title={`Chỉ xem dự án ở chặng ${nhan}`}
                  className={clsx('block w-full min-w-28 rounded-lg px-3 py-2 text-left transition', chon === ma ? 'bg-accent-50 ring-2 ring-accent-600' : 'hover:bg-slate-50')}>
                  <span className="block whitespace-nowrap text-[11px] font-semibold uppercase tracking-wide text-slate-500">{nhan}</span>
                  <span className="mt-0.5 flex items-baseline gap-1.5 whitespace-nowrap">
                    <span className="so text-lg font-semibold text-navy-900">{d.so}</span>
                    {d.tre > 0 && <span className="so text-xs font-semibold text-rose-700">{d.tre} trễ</span>}</span>
                </button>
              </li>
            </Fragment>);
        })}
      </ol>
    </nav>
  );
}
