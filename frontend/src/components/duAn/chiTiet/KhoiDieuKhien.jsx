/**
 * Các khối của tab Điều khiển (docs/29). Chỉ vẽ; số đã tính ở lib/dieuKhienDuAn.js. Mỗi khối có nút "Xem" sang tab chi tiết.
 * Thẻ chỉ có tóm tắt: ghi "cần quyền ở <công ty>", không hiện số đoán.
 */
import clsx from 'clsx';
import { ArrowRight, Check } from 'lucide-react';
import { gioNgayVN, ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import { doTre, lichSuGiaHan } from '../../../lib/dieuKhienDuAn';
import { Nhan } from '../../HuyHieu';
import { tenDeNghi } from '../../module/DeNghiHan';
import { khoiCua, TenThe } from './chung';
import { noiDung } from './TabKhac';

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

export function OSo({ nhan, so, mau, phu }) {
  return (
    <div className="min-w-0 rounded-lg bg-slate-50 px-3 py-2.5">
      <div className="nhan-nho truncate">{nhan}</div>
      <div className={clsx('so mt-0.5 break-words text-[clamp(15px,1.4vw,20px)] font-bold leading-tight tracking-[-0.02em]', mau)}>{so}</div>
      {phu && <div className="truncate text-xs text-slate-500">{phu}</div>}
    </div>
  );
}

/** Các công ty có thẻ mình chỉ xem tóm tắt (chi = mã phần để giới hạn) → một dòng "chưa tính …, cần quyền ở …". */
export function ThieuQuyen({ d, chi }) {
  const ct = [...new Set(d.the.filter((x) => !x.mo_duoc && (!chi || x.module_ma === chi)).map((x) => x.cong_ty))];
  return ct.length > 0 && <p className="mt-2 text-xs text-slate-500">Chưa tính thẻ chỉ xem tóm tắt — cần quyền ở {ct.join(', ')}.</p>;
}

/** 5 giai đoạn × mỗi phần (giai_doan_du_an 403): thẻ tóm tắt vẫn biết giai đoạn, không thấy cột. */
export function BangGiaiDoan({ d, gd }) {
  const khoi = khoiCua(d);
  return (
    <div className="space-y-2">
      {gd.map((g) => {
        const k = khoi.find((x) => x.ma === g.module_ma); const x = k?.the.find((t) => t.id === g.id);
        if (!x) return null;
        return (
          <div key={g.id} className="grid gap-1.5 md:grid-cols-[11rem_1fr] md:items-center">
            <div className="min-w-0 text-[13px]"><span className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</span>
              <span className="block truncate"><TenThe x={x} /></span></div>
            <ol className="grid grid-cols-5 gap-1" aria-label={`${k.ten}: 5 giai đoạn`}>
              {g.ten.map((ten, i) => {
                const so = i + 1; const xong = g.gd && (so < g.gd || (g.ket_thuc && so === g.gd)); const dang = !g.ket_thuc && g.gd === so;
                return (
                  <li key={so} aria-current={dang ? 'step' : undefined} title={ten}
                    className={clsx('flex min-w-0 items-center gap-1 truncate rounded-md border px-2 py-1.5 text-xs font-semibold',
                      dang ? 'border-accent-600 bg-accent-50 text-accent-700' : xong ? 'border-emerald-200 bg-emerald-50/60 text-emerald-800' : 'border-slate-200 bg-white text-slate-500')}>
                    {xong && <Check className="size-3.5 shrink-0" aria-hidden />}<span className="truncate">{so}. {ten}</span></li>);
              })}
            </ol>
          </div>);
      })}
    </div>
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

export function BangViec({ ds }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-[13px]">
        <thead><tr className="text-left text-[11px] font-semibold uppercase tracking-wide text-slate-500">
          <th className="py-1.5 pr-3 font-semibold">Thẻ</th><th className="py-1.5 pr-3 font-semibold">Xong / tổng</th>
          <th className="py-1.5 pr-3 text-right font-semibold">Chặn</th><th className="py-1.5 text-right font-semibold">Quá hạn</th></tr></thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((r) => (
            <tr key={r.x.id}>
              <td className="max-w-[12rem] truncate py-2 pr-3"><span className="text-slate-500">{r.x.module}</span> <TenThe x={r.x} /></td>
              {!r.xem ? <td colSpan={3} className="py-2 text-xs text-slate-500">Cần quyền ở {r.x.cong_ty}</td> : <>
                <td className="py-2 pr-3"><span className="so">{r.xong} / {r.tong}</span>
                  <span className="mt-1 block h-1 w-24 overflow-hidden rounded-full bg-slate-100"><span className="block h-full bg-emerald-500" style={{ width: `${r.tong ? (100 * r.xong) / r.tong : 0}%` }} /></span></td>
                <td className={clsx('so py-2 pr-3 text-right', r.chan ? 'font-semibold text-rose-600' : 'text-slate-500')}>{r.chan}</td>
                <td className={clsx('so py-2 text-right', r.qua_han ? 'font-semibold text-amber-700' : 'text-slate-500')}>{r.qua_han}</td></>}
            </tr>))}
        </tbody>
      </table>
    </div>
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

export function NhatKyGan({ d, the }) {
  const ds = d.lich_su.slice(0, 5);
  if (!ds.length) return <p className={TRONG_NHO}>Chưa có thay đổi nào trên các thẻ bạn xem được.</p>;
  return (
    <ul className="divide-y divide-slate-100">
      {ds.map((k, i) => (
        <li key={i} className="flex flex-wrap items-baseline gap-x-3 gap-y-0.5 py-2 text-[13px]">
          <span className="so w-28 shrink-0 text-xs text-slate-500">{gioNgayVN(k.luc)}</span>
          <span className="min-w-0 flex-1 basis-40">{noiDung(k)}</span>
          <span className="text-xs text-slate-500">{k.nguoi || 'Hệ thống'} · #{the.get(k.ban_ghi_id)?.so}</span>
        </li>))}
    </ul>
  );
}
