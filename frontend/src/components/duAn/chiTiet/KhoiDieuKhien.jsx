/**
 * Các khối dùng chung của tab Cần xử lý và Tiến độ (trước là tab Điều khiển, docs/29; khối chỉ đếm đã bỏ 17/12). Chỉ vẽ; số đã tính ở lib/dieuKhienDuAn.js. Mỗi khối có nút "Xem" sang tab chi tiết.
 * Thẻ chỉ có tóm tắt: ghi "cần quyền ở <công ty>", không hiện số đoán.
 */
import clsx from 'clsx';
import { ArrowRight } from 'lucide-react';
import { ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import { doTre, lichSuGiaHan } from '../../../lib/dieuKhienDuAn';
import { Nhan } from '../../HuyHieu';
import { tenDeNghi } from '../../module/DeNghiHan';

export const TEN_BEN = { khach: ['Khách', 'vang'], noi_bo: ['Nội bộ', 'do'], ben_thu_ba: ['Bên thứ ba', 'xam'] };
const TRONG_NHO = 'py-3 text-[13px] text-slate-500';

export function Khoi({ tieuDe, xem, children, className }) {
  return (
    <section className={clsx('the p-4 sm:p-5', className)} aria-label={tieuDe}>
      <div className="mb-3 flex items-center gap-2">
        <h2 className="text-[15px] font-semibold text-navy-900">{tieuDe}</h2>
        {xem && <button type="button" onClick={xem} className="ml-auto flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline">
          Xem<ArrowRight className="size-3.5" aria-hidden /><span className="sr-only"> {tieuDe}</span></button>}
      </div>
      {children}
    </section>
  );
}

export function MocHan({ moc, hom }) {
  return (
    <ul className="divide-y divide-slate-100">
      {moc.map((m) => {
        const [chu, mau] = m.can_quyen ? ['Cần quyền', 'xam'] : m.ngay || m.xong ? doTre(m.ngay, m.xong, hom) : ['Chưa có', 'xam'];
        return (
          <li key={m.ma} className="flex flex-wrap items-center gap-x-3 gap-y-0.5 py-2 text-[13px]">
            <span className="min-w-0 flex-1 basis-32 font-medium">{m.ten}</span>
            {m.ngay && <span className="so text-slate-700">{ngayVN(m.ngay)}</span>}
            {m.ghi && <span className="text-xs text-slate-500">{m.ghi}</span>}
            <Nhan mau={mau}>{chu}</Nhan>
          </li>);
      })}
    </ul>
  );
}

export function DeNghiCho({ ds, the }) {
  if (!ds) return <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
  if (!ds.length) return <p className={TRONG_NHO}>Không có đề nghị đổi hạn nào đang chờ.</p>;
  return (
    <ul className="divide-y divide-slate-100">
      {ds.map((r) => {
        const x = the.get(r.ban_ghi_id); const [ben, mau] = TEN_BEN[r.ben_tre] || [];
        return (
          <li key={r.id} className="py-2 text-[13px]">
            <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5">
              <span className="font-medium">{tenDeNghi(r.loai)}</span>
              {x && <span className="text-slate-500">{x.module} #{x.so}</span>}
              <span className="so">{ngayVN(r.han_cu)} → {ngayVN(r.han_moi)}</span>
              {ben && <Nhan mau={mau}>{ben}</Nhan>}<Nhan mau="lam">Chờ duyệt</Nhan>
            </div>
            <p className="truncate text-xs text-slate-500">{r.cua_toi ? 'Bạn gửi' : r.nguoi_gui} · {r.ly_do}</p>
          </li>);
      })}
    </ul>
  );
}

export function GiaHan({ d, the }) {
  const ds = lichSuGiaHan(d.lich_su).slice(0, 6);
  if (!ds.length) return <p className={TRONG_NHO}>Chưa đổi hạn lần nào trên các thẻ bạn xem được.</p>;
  return (
    <ul className="divide-y divide-slate-100">
      {ds.map((k, i) => {
        const x = the.get(k.ban_ghi_id); const [ben, mau] = TEN_BEN[k.ben] || [];
        return (
          <li key={i} className="py-2 text-[13px]">
            <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5">
              <span className="so text-xs text-slate-500">{ngayCuaLuc(k.luc)}</span>
              {x && <span className="text-slate-500">{x.module} #{x.so}</span>}
              <span className="so">{ngayVN(k.han_cu)} → {ngayVN(k.han_moi)}</span>
              {ben ? <Nhan mau={mau}>{ben}</Nhan> : k.kieu && <Nhan>{k.kieu}</Nhan>}
            </div>
            {(k.ly_do || k.nguoi) && <p className="truncate text-xs text-slate-500">{[k.nguoi, k.ly_do].filter(Boolean).join(' · ')}</p>}
          </li>);
      })}
    </ul>
  );
}

