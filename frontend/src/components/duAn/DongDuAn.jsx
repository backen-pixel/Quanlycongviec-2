/**
 * Kiểu xem Danh sách của trang Dự án: mỗi dự án một dòng — đầu dòng (deal, khách, dự báo, phụ trách, xưởng → đội lắp, hạn đang chạy hoặc số ngày chờ, % tiến độ, phát sinh mở)
 * + ba cột CRM → Sản xuất → Lắp đặt (TheNho của khối Hành trình; module khác nếu luồng đi tiếp). Tên dự án mở trang chi tiết /du-an/<id deal>.
 */
import { Fragment } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronRight, Route } from 'lucide-react';
import { ngayVN } from '../../lib/dinhDang';
import { Nhan } from '../HuyHieu';
import { CHANG, TheNho } from '../module/khoi/KhoiHanhTrinh';
import { NhanDuBao, TienDo, choChu, donViChu, hanChu } from './TheDuAn';

export default function DongDuAn({ p }) {
  const khac = [...new Map(p.the.filter((x) => !CHANG.some(([m]) => m === x.module_ma)).map((x) => [x.module_ma, [x.module_ma, x.module, Route]])).values()];
  const cot = [...CHANG, ...khac].map(([ma, ten, Icon]) => [ma, ten, Icon, ma === 'crm' ? [p] : p.the.filter((x) => x.module_ma === ma)]);
  return (
    <section className="the p-4" aria-label={`Dự án #${p.so} ${p.tieu_de}`}>
      <div className="mb-3 flex flex-wrap items-center gap-x-3 gap-y-1.5">
        <Link to={`/du-an/${p.id}`} className="min-w-0 truncate text-[14px] font-semibold hover:text-accent-700 hover:underline"><span className="so text-slate-500">#{p.so}</span> {p.tieu_de}</Link>
        {p.khach && <span className="truncate text-[13px] text-slate-600">{p.khach}</span>}
        <NhanDuBao p={p} />
        {p.phat_sinh_mo > 0 && <Nhan mau="vang">{p.phat_sinh_mo} phát sinh mở</Nhan>}
        <span className="so ml-auto text-xs text-slate-500">{[p.phu_trach || 'Chưa giao', donViChu(p), hanChu(p) || choChu(p) || (p.ngay_lap && `Lắp ${ngayVN(p.ngay_lap)}`)].filter(Boolean).join(' · ')}</span>
        <TienDo p={p} className="w-full sm:w-56" />
      </div>
      <ol className="flex flex-col gap-2 md:flex-row md:items-stretch">
        {cot.map(([ma, ten, Icon, ds], i) => (
          <Fragment key={ma}>
            {i > 0 && <li aria-hidden className="flex justify-center text-slate-300 md:items-center"><ChevronRight className="size-4 rotate-90 md:rotate-0" /></li>}
            <li className={clsx('min-w-0 flex-1 rounded-xl p-2', ds.some((x) => x.qua_han) ? 'bg-rose-50/60' : 'bg-slate-50')}>
              <div className="mb-1.5 flex items-center gap-1.5 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><Icon className="size-3.5" aria-hidden />{ten}</div>
              <div className="space-y-1.5">
                {ds.map((x) => <TheNho key={x.id} x={x} />)}
                {!ds.length && <p className="px-1 py-2 text-[13px] text-slate-500">Chưa bàn giao</p>}
              </div>
            </li>
          </Fragment>))}
      </ol>
    </section>
  );
}
