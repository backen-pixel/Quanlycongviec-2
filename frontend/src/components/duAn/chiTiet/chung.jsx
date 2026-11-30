/**
 * Phần dùng chung của trang Chi tiết dự án (285): gom thẻ theo khối CRM → Sản xuất → Lắp đặt, tên thẻ (bấm mở khi xem được),
 * khung "mỗi thẻ một khối" — thẻ chỉ có tóm tắt (mo_duoc = false) thì nói rõ cần quyền ở đơn vị nào, không để trống.
 */
import { Link } from 'react-router-dom';
import { Route } from 'lucide-react';
import { CHANG } from '../../module/khoi/KhoiHanhTrinh';

export const TRONG = 'the p-10 text-center text-[13px] text-slate-500';
export const duongThe = (x) => `/modules/${x.module_ma}?record=${x.id}`;

/** [{ ma, ten, Icon, the[] }] theo thứ tự CRM · Sản xuất · Lắp đặt (+ module khác nếu chuỗi đi tiếp). Deal là thẻ của khối CRM. */
export function khoiCua(d) {
  const tat = [d.deal, ...d.the];
  const khac = [...new Map(tat.filter((x) => !CHANG.some(([m]) => m === x.module_ma)).map((x) => [x.module_ma, [x.module_ma, x.module, Route]])).values()];
  return [...CHANG, ...khac].map(([ma, ten, Icon]) => ({ ma, ten, Icon, the: tat.filter((x) => x.module_ma === ma) }));
}

/** Nhãn chặng đang chạy: [chữ, màu Nhan]. Xưởng còn mở thì là đang sản xuất, kể cả khi thẻ Lắp đặt đã lập sẵn. */
export function changCua(d) {
  const mo = (ma) => d.the.some((x) => x.module_ma === ma && !x.ket_thuc_luc);
  if (mo('san_xuat')) return ['Đang sản xuất', 'lam'];
  if (mo('ldvc')) return ['Đang giao, lắp', 'lam'];
  return d.the.some((x) => ['san_xuat', 'ldvc'].includes(x.module_ma)) ? ['Đã lắp xong', 'xanh'] : ['Chưa bàn giao', 'xam'];
}

export function TenThe({ x }) {
  const ten = <><span className="so text-slate-500">#{x.so}</span> {x.tieu_de}</>;
  return x.mo_duoc
    ? <Link to={duongThe(x)} className="font-semibold text-navy-900 hover:text-accent-700 hover:underline">{ten}</Link>
    : <span className="font-semibold text-navy-900" title="Bạn chỉ xem được tóm tắt thẻ này">{ten}</span>;
}

export function ChiTomTat({ x, gi }) {
  return <p className="rounded-lg border border-dashed border-slate-200 px-3 py-3 text-[13px] text-slate-500">Bạn chỉ xem được tóm tắt thẻ này — cần quyền ở {x.cong_ty} để xem {gi}.</p>;
}

/** Mỗi thẻ của dự án một khối. children(x) vẽ phần thân của thẻ xem được; phai(x) = góc phải đầu khối. tomTat(x) thay câu "chỉ tóm tắt" khi cần. */
export function TheoThe({ d, gi, phai, tomTat, children }) {
  return (
    <div className="space-y-4">
      {khoiCua(d).flatMap((k) => k.the.map((x) => (
        <section key={x.id} className="the p-4 sm:p-5" aria-label={`${k.ten} #${x.so} ${x.tieu_de}`}>
          <div className="mb-3 flex flex-wrap items-center gap-x-3 gap-y-1">
            <span className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</span>
            <span className="min-w-0 truncate text-[14px]"><TenThe x={x} /></span>
            <span className="text-xs text-slate-500">{x.cong_ty}</span>
            <span className="ml-auto flex items-center gap-2 text-xs text-slate-500">{phai?.(x)}</span>
          </div>
          {x.mo_duoc ? children(x) : tomTat ? tomTat(x) : <ChiTomTat x={x} gi={gi} />}
        </section>)))}
    </div>
  );
}
