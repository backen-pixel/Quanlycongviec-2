/**
 * Phần dùng chung của hai khối gộp trên Tổng quan dự án (docs/23 B3, B4): tải dữ liệu, khung khối, ô số, danh sách ngắn.
 * Quy ước dữ liệu: undefined = đang tải · null = người xem không có quyền với khối (ẩn hẳn) · { loi } = lỗi khác · còn lại = số liệu.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';

export function useKhoiGop(duong, congTyId) {
  const [d, setD] = useState(undefined);
  useEffect(() => {
    let con = true;
    setD(undefined);
    api.get(`/du-an-gop/${duong}`, { params: { cong_ty_id: congTyId } })
      .then((r) => con && setD(r.data ?? null))
      .catch((e) => con && setD(e.response?.status === 403 ? null : { loi: loiCua(e) }));
    return () => { con = false; };
  }, [duong, congTyId]);
  return d;
}

/** Khung một khối. `to` có thì tiêu đề bấm sang phần đó. children(d) chỉ chạy khi đã có số liệu. */
export function KhungKhoi({ icon: Icon, tieuDe, to, phu, d, children }) {
  if (d === null) return null;
  return (
    <section className="the p-4" aria-label={tieuDe}>
      <h2 className="mb-3 flex flex-wrap items-center gap-x-2 gap-y-1 text-[15px] font-semibold">
        <Icon className="size-4 shrink-0 text-slate-500" aria-hidden />
        {to ? <Link to={to} className="hover:text-accent-700 hover:underline">{tieuDe}</Link> : tieuDe}
        {d && !d.loi && phu && <span className="text-xs font-normal text-slate-500">{phu(d)}</span>}
      </h2>
      {d === undefined ? <div className="h-20 animate-pulse rounded-lg bg-slate-100" aria-label="Đang tải" />
        : d.loi ? <BaoLoi>{d.loi}</BaoLoi> : children(d)}
    </section>
  );
}

/** Ô số. Có onClick thì là nút mở / đóng danh sách ngắn bên dưới (mo = đang mở). so == null → không vẽ ô. */
export function OSo({ nhan, so, phu, mau, onClick, mo }) {
  if (so == null) return null;
  const trong = (
    <>
      <span className="nhan-nho block">{nhan}</span>
      <span className={clsx('so mt-1 block break-words text-[clamp(16px,1.5vw,22px)] font-bold leading-tight tracking-[-0.02em]', mau)}>{so}</span>
      {phu && <span className="mt-0.5 block text-xs text-slate-500">{phu}</span>}
    </>);
  const khung = 'rounded-lg bg-slate-50 px-3 py-2.5 text-left';
  if (!onClick) return <div className={khung}>{trong}</div>;
  return <button type="button" onClick={onClick} aria-expanded={!!mo} className={clsx(khung, 'transition hover:bg-slate-100', mo && 'ring-2 ring-accent-600')}>{trong}</button>;
}

/** Danh sách ngắn mở ngay trong khối. */
export function DsNgan({ tieuDe, ds, children }) {
  return (
    <div className="mt-3 border-t border-slate-100 pt-3">
      <div className="nhan-nho mb-1">{tieuDe}</div>
      {!ds.length ? <p className="py-2 text-[13px] text-slate-500">Không có dòng nào.</p>
        : <ul className="divide-y divide-slate-100">{ds.map((x, i) => <li key={i} className="flex flex-wrap items-baseline gap-x-2 gap-y-0.5 py-2 text-[13px]">{children(x)}</li>)}</ul>}
    </div>
  );
}

/** Tên dự án: bấm mở trang dự án khi mở được, không thì chỉ là chữ. */
export function TenDuAn({ x, mo = true }) {
  const cls = 'min-w-0 flex-1 basis-40 truncate font-medium';
  return mo ? <Link to={`/projects/${x.deal_id}`} className={clsx(cls, 'hover:text-accent-700 hover:underline')}>{x.tieu_de}</Link> : <span className={cls}>{x.tieu_de}</span>;
}

/** "còn 2 ngày" · "hôm nay" · "quá 3 ngày" — n = số ngày còn lại (âm = đã quá). */
export const conNgay = (n) => (n > 0 ? `còn ${n} ngày` : n === 0 ? 'hôm nay' : `quá ${-n} ngày`);
