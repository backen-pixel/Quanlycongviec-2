/**
 * Kiểu xem Danh sách của trang Dự án: mỗi dự án một dòng bảng — Dự án (tên, khách) · ĐANG Ở (nhãn phần + giai đoạn + đứng mấy ngày) ·
 * Hành trình (7 chấm) · Tiến độ · Trạng thái · Hạn (hoàn thiện, lắp) · Phụ trách (xưởng → đội lắp). Bấm mũi tên để mở chuỗi thẻ
 * CRM → Sản xuất → Lắp đặt (TheNho của khối Hành trình). Tên dự án mở trang chi tiết /du-an/<id deal>. Không có tiền.
 */
import { Fragment, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronDown, ChevronRight, Route } from 'lucide-react';
import { chuCaiDau, ngayVN } from '../../lib/dinhDang';
import { changCua } from '../../lib/duAn';
import { ChuCai, Nhan } from '../HuyHieu';
import { CHANG, TheNho } from '../module/khoi/KhoiHanhTrinh';
import { ChamHanhTrinh, DangO } from './DangO';
import { NhanDuBao, TienDo, donViChu } from './TheDuAn';

// lưới chung của dòng tiêu đề và dòng dự án (từ lg); dưới lg các ô xếp chồng
const LUOI = 'lg:grid lg:grid-cols-[minmax(0,2.1fr)_minmax(0,1.7fr)_7.5rem_minmax(0,1.2fr)_minmax(0,1.1fr)_7.5rem_minmax(0,1.3fr)_2.25rem] lg:items-center lg:gap-4';
const DAU_O = 'text-[11px] font-semibold uppercase tracking-wide text-slate-500';

export function DauBangDuAn() {
  return (
    <div className={clsx('hidden px-4 pb-1', LUOI)} aria-hidden>
      {['Dự án', 'Đang ở', 'Hành trình', 'Hoàn thành', 'Trạng thái', 'Hạn', 'Phụ trách', ''].map((t, i) => <span key={i} className={DAU_O}>{t}</span>)}
    </div>
  );
}

// hai mốc hạn: ngày hoàn thiện sản xuất (khi đang ở phần Sản xuất) và ngày lắp; mốc đang chạy mà dự án trễ thì tô đỏ
function Han({ p }) {
  const sx = changCua(p) === 'san_xuat' ? p.han_dang_chay : null;
  const tre = p.du_bao === 'tre';
  if (!sx && !p.ngay_lap) return <span className="text-xs text-slate-400">Chưa có hạn</span>;
  return (
    <span className="so block text-xs leading-5 text-slate-600">
      {sx && <span className={clsx('block', tre && 'font-semibold text-rose-700')}>Hoàn thiện {ngayVN(sx).slice(0, 5)}</span>}
      {p.ngay_lap && <span className={clsx('block', tre && !sx && 'font-semibold text-rose-700')}>Lắp {ngayVN(p.ngay_lap).slice(0, 5)}</span>}
    </span>
  );
}

/** tiep (docs/26 M3, chỉ ở "Dự án của tôi"): { chu, mau } việc tiếp theo của Sale; false = không có việc; undefined = không hiện */
export default function DongDuAn({ p, tiep }) {
  const [mo, setMo] = useState(false);
  const khac = [...new Map(p.the.filter((x) => !CHANG.some(([m]) => m === x.module_ma)).map((x) => [x.module_ma, [x.module_ma, x.module, Route]])).values()];
  const cot = [...CHANG, ...khac].map(([ma, ten, Icon]) => [ma, ten, Icon, ma === 'crm' ? [p] : p.the.filter((x) => x.module_ma === ma)]);
  return (
    <section className="the px-4 py-3" aria-label={`Dự án #${p.so} ${p.tieu_de}`}>
      <div className={clsx('space-y-2 lg:space-y-0', LUOI)}>
        <div className="min-w-0">
          <Link to={`/du-an/${p.id}`} className="block truncate text-[14px] font-semibold text-navy-900 hover:text-accent-700 hover:underline" title={p.tieu_de}>
            <span className="so text-slate-500">#{p.so}</span> {p.tieu_de}</Link>
          <span className="block truncate text-xs text-slate-500">{p.khach || 'Chưa gắn khách'}</span>
        </div>
        <DangO p={p} />
        <ChamHanhTrinh p={p} />
        <TienDo p={p} />
        <span className="flex flex-wrap items-center gap-1"><NhanDuBao p={p} />{p.phat_sinh_mo > 0 && <Nhan mau="vang">{p.phat_sinh_mo} phát sinh</Nhan>}
          {tiep !== undefined && <span className="block w-full text-xs"><span className="text-slate-500">Tiếp: </span>
            {tiep ? <span className={clsx('font-semibold', tiep.mau === 'do' ? 'text-rose-700' : tiep.mau === 'vang' ? 'text-amber-700' : 'text-slate-700')}>{tiep.chu}</span>
              : <span className="text-slate-400">—</span>}</span>}</span>
        <Han p={p} />
        <span className="flex min-w-0 items-center gap-2">
          <ChuCai chu={chuCaiDau(p.phu_trach || '?')} co="ti" />
          <span className="min-w-0"><span className="block truncate text-[13px] text-slate-800">{p.phu_trach || 'Chưa giao'}</span>
            {donViChu(p) && <span className="block truncate text-xs text-slate-500">{donViChu(p)}</span>}</span>
        </span>
        <button type="button" onClick={() => setMo(!mo)} aria-expanded={mo} aria-label={mo ? 'Thu chuỗi thẻ' : 'Xem chuỗi thẻ'} title="Chuỗi thẻ CRM → Sản xuất → Lắp đặt"
          className="flex size-9 items-center justify-center rounded-lg text-slate-500 hover:bg-slate-100 hover:text-slate-800">
          <ChevronDown className={clsx('size-4 transition-transform', mo && 'rotate-180')} aria-hidden /></button>
      </div>
      {mo && (
        <ol className="mt-3 flex flex-col gap-2 border-t border-slate-100 pt-3 md:flex-row md:items-stretch">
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
        </ol>)}
    </section>
  );
}
