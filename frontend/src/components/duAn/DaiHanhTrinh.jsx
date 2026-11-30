/**
 * A1 — Dải hành trình của trang Tổng quan dự án (287, docs/23): bảy chặng nối nhau, GOM THEO PHẦN của ERP (CRM · Sản xuất · Lắp đặt ·
 * Kế toán · Xong, mỗi phần một màu + biểu tượng như nhãn "Đang ở" của từng dự án). Mỗi chặng: số dự án + số trễ.
 * Bấm một chặng = lọc danh sách bên dưới (bấm lại để bỏ). Chặng cuối chỉ đếm dự án xong trong tháng này. Điện thoại: cuộn ngang trong khung.
 */
import { Fragment } from 'react';
import clsx from 'clsx';
import { ChevronRight } from 'lucide-react';
import { CHANG7, PHAN_CHANG, TEN_PHAN } from '../../lib/duAn';
import { ICON_PHAN, MAU_PHAN } from './DangO';

// [phần, các chặng của phần] theo đúng thứ tự hành trình
const NHOM = CHANG7.reduce((ds, c) => {
  const phan = PHAN_CHANG[c[0]];
  if (ds.at(-1)?.[0] === phan) ds.at(-1)[1].push(c); else ds.push([phan, [c]]);
  return ds;
}, []);

export default function DaiHanhTrinh({ dem, chon, onChon }) {
  return (
    <nav aria-label="Hành trình dự án" className="the mb-4 overflow-x-auto p-3">
      <ol className="flex min-w-max items-stretch gap-2">
        {NHOM.map(([phan, chang], n) => {
          const Icon = ICON_PHAN[phan];
          return (
            <Fragment key={phan}>
              {n > 0 && <li aria-hidden className="flex items-center text-slate-300"><ChevronRight className="size-5" /></li>}
              <li className="flex-1" style={{ flexGrow: chang.length }}>
                <p className={clsx('mb-1 flex items-center gap-1.5 px-1 text-[11px] font-bold uppercase tracking-wide', MAU_PHAN[phan][2])}>
                  <Icon className="size-3.5" aria-hidden />{TEN_PHAN[phan]}</p>
                <ol className={clsx('flex items-stretch gap-1 rounded-xl p-1 ring-1', MAU_PHAN[phan][0].replace(/text-\S+/, ''))}>
                  {chang.map(([ma, ten]) => {
                    const d = dem[ma]; const nhan = ma === 'xong' ? 'Xong tháng này' : ten;
                    return (
                      <li key={ma} className="flex-1">
                        <button type="button" aria-pressed={chon === ma} onClick={() => onChon(chon === ma ? '' : ma)} title={`Chỉ xem dự án ở chặng ${nhan}`}
                          className={clsx('block h-full w-full min-w-28 rounded-lg bg-white px-3 py-2 text-left transition', chon === ma ? 'ring-2 ring-accent-600' : 'hover:bg-white/60')}>
                          <span className="block whitespace-nowrap text-[11px] font-semibold uppercase tracking-wide text-slate-500">{nhan}</span>
                          <span className="mt-0.5 flex items-baseline gap-1.5 whitespace-nowrap">
                            <span className={clsx('so text-xl font-semibold', d.so ? 'text-navy-900' : 'text-slate-300')}>{d.so}</span>
                            {d.tre > 0 && <span className="so text-xs font-semibold text-rose-700">{d.tre} trễ</span>}</span>
                        </button>
                      </li>);
                  })}
                </ol>
              </li>
            </Fragment>);
        })}
      </ol>
    </nav>
  );
}
