/**
 * Kiểu xem Danh sách của trang Dự án (gọn, docs/30): mỗi dự án chính (deal CRM) một dòng — Dự án (tên, khách) · Chặng trục chính (+ đứng mấy ngày) ·
 * Hoàn thành · Dự báo (+ hạn hoàn thiện / lắp) · Việc tiếp theo · Sale phụ trách. Hành trình thẻ con (xưởng, lắp) chỉ xem trong trang dự án
 * /projects/<id deal> (16/12, "Bỏ bớt"). Không có tiền.
 */
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronRight } from 'lucide-react';
import { chuCaiDau, ngayVN } from '../../lib/dinhDang';
import { changCua } from '../../lib/duAn';
import { ChuCai, Nhan } from '../HuyHieu';
import { ChangChinh, NhanDuBao, TienDo, choChu } from './TheDuAn';

// lưới chung của dòng tiêu đề và dòng dự án (từ lg); dưới lg các ô xếp chồng
const LUOI = 'lg:grid lg:grid-cols-[minmax(0,1.8fr)_minmax(0,1.4fr)_minmax(0,1.4fr)_minmax(0,1.3fr)_minmax(0,1.3fr)_minmax(0,1.2fr)_2.25rem] lg:items-center lg:gap-4';
const DAU_O = 'text-[11px] font-semibold uppercase tracking-wide text-slate-500';

export function DauBangDuAn() {
  return (
    <div className={clsx('hidden px-4 pb-1', LUOI)} aria-hidden>
      {['Dự án', 'Chặng', 'Hoàn thành', 'Dự báo', 'Việc tiếp theo', 'Phụ trách', ''].map((t, i) => <span key={i} className={DAU_O}>{t}</span>)}
    </div>
  );
}

// hai mốc hạn: ngày hoàn thiện sản xuất (khi đang ở phần Sản xuất) và ngày lắp; mốc đang chạy mà dự án trễ thì tô đỏ
function Han({ p }) {
  const sx = changCua(p) === 'san_xuat' ? p.han_dang_chay : null;
  const tre = p.du_bao === 'tre';
  if (!sx && !p.ngay_lap) return null;
  return (
    <span className="mt-1 block text-xs leading-5 text-slate-500">
      {sx && <span className="block whitespace-nowrap">Hoàn thiện <b className={clsx('so font-semibold', tre ? 'text-rose-700' : 'text-slate-700')}>{ngayVN(sx).slice(0, 5)}</b></span>}
      {p.ngay_lap && <span className="block whitespace-nowrap">Lắp <b className={clsx('so font-semibold', tre && !sx ? 'text-rose-700' : 'text-slate-700')}>{ngayVN(p.ngay_lap).slice(0, 5)}</b></span>}
    </span>
  );
}

/** tiep (docs/26 M3, docs/30): { chu, mau } việc tiếp theo; null = không có việc */
export default function DongDuAn({ p, tiep }) {
  return (
    <section className="the px-4 py-3" aria-label={`Dự án #${p.so} ${p.tieu_de}`}>
      <div className={clsx('space-y-2 lg:space-y-0', LUOI)}>
        <div className="min-w-0">
          <Link to={`/projects/${p.id}`} className="block truncate text-[14px] font-semibold text-navy-900 hover:text-accent-700 hover:underline" title={p.tieu_de}>
            <span className="so text-slate-500">#{p.so}</span> {p.tieu_de}</Link>
          <span className="block truncate text-xs text-slate-500">{p.khach || 'Chưa gắn khách'}</span>
        </div>
        <span className="block"><ChangChinh p={p} />{choChu(p) && <span className="so block text-xs text-slate-500">{choChu(p)}</span>}</span>
        <TienDo p={p} />
        <span className="block"><span className="flex flex-wrap items-center gap-1"><NhanDuBao p={p} />{p.phat_sinh_mo > 0 && <Nhan mau="vang">{p.phat_sinh_mo} phát sinh</Nhan>}</span><Han p={p} /></span>
        <span className="block text-[13px]"><span className="text-slate-500 lg:sr-only">Tiếp: </span>
          {tiep ? <span className={clsx('font-semibold', tiep.mau === 'do' ? 'text-rose-700' : tiep.mau === 'vang' ? 'text-amber-700' : 'text-slate-700')}>{tiep.chu}</span>
            : <span className="text-slate-400">—</span>}</span>
        <span className="flex min-w-0 items-center gap-2">
          <ChuCai chu={chuCaiDau(p.phu_trach || '?')} co="ti" />
          <span className="min-w-0 truncate text-[13px] text-slate-800" title="Sale phụ trách deal">{p.phu_trach || 'Chưa giao'}</span>
        </span>
        <Link to={`/projects/${p.id}`} aria-label={`Mở dự án #${p.so}`} title="Hành trình xưởng, lắp, thu tiền xem trong trang dự án"
          className="flex size-9 items-center justify-center rounded-lg text-slate-500 hover:bg-slate-100 hover:text-slate-800">
          <ChevronRight className="size-4" aria-hidden /></Link>
      </div>
    </section>
  );
}
