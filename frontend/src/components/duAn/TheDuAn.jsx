/**
 * Mảnh dùng chung của trang Dự án (284 → 287): nhãn dự báo, thanh % tiến độ, hạn đang chạy, xưởng → đội lắp, thẻ dự án gọn (Kanban theo chặng, xem theo Hạn).
 * Bấm thẻ mở trang chi tiết dự án /projects/<id deal>. Không có tiền.
 */
import { Link } from 'react-router-dom';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { CACH_TINH_HOAN_THANH, chang7Cua, changCua, nhanDuBao, phanTramHoanThanh, soNgayCho } from '../../lib/duAn';
import { Nhan } from '../HuyHieu';
import { DangO } from './DangO';

export function NhanDuBao({ p }) {
  const [chu, mau] = nhanDuBao(p);
  return <Nhan mau={mau}>{chu}</Nhan>;
}

/** Hạn của chặng đang chạy: đang sản xuất → hạn hoàn thiện; đang giao, lắp → ngày lắp. */
export const hanChu = (p) => (p.han_dang_chay ? `${changCua(p) === 'san_xuat' ? 'Hạn SX' : 'Hạn lắp'} ${ngayVN(p.han_dang_chay)}` : '');

/** Đang đứng chờ ở một chặng "chờ…" được mấy ngày (287); chặng đang làm thì không ghi. */
export function choChu(p) {
  const n = chang7Cua(p).startsWith('cho_') ? soNgayCho(p, homNay()) : null;
  return n ? `Chờ ${n} ngày` : '';
}

/** Xưởng → đội lắp của dự án (tên công ty của thẻ Sản xuất / Lắp đặt đầu chuỗi). */
export const donViChu = (p) => [p.xuong, p.doi_lap].filter(Boolean).join(' → ');

/** 5.6: % hoàn thành theo 7 chặng (trọng số công sức — lib/duAn.js); việc xong / tổng (chỉ việc mình xem được) ghi kèm. */
export function TienDo({ p, className }) {
  const pt = phanTramHoanThanh(chang7Cua(p));
  const viec = p.tien_do?.tong ? `${p.tien_do.xong}/${p.tien_do.tong} việc · ` : '';
  return (
    <span className={`flex items-center gap-2 ${className || ''}`} title={`${CACH_TINH_HOAN_THANH}. Việc: chỉ đếm việc bạn xem được.`}>
      <span className="h-1.5 min-w-12 flex-1 overflow-hidden rounded-full bg-slate-200" role="progressbar" aria-valuenow={pt} aria-valuemin={0} aria-valuemax={100} aria-label="Hoàn thành">
        <span className="block h-full rounded-full bg-accent-600" style={{ width: `${pt}%` }} /></span>
      <span className="so shrink-0 text-xs text-slate-600">{viec}<b className="font-semibold text-slate-800">{pt}%</b></span>
    </span>
  );
}

export function TheDuAn({ p }) {
  return (
    <Link to={`/projects/${p.id}`} className="block rounded-lg border border-slate-200 bg-white px-3 py-2 text-[13px] hover:border-accent-600/50 hover:bg-accent-50/40">
      <span className="block truncate font-semibold text-navy-900"><span className="so text-slate-500">#{p.so}</span> {p.tieu_de}</span>
      {p.khach && <span className="block truncate text-xs text-slate-500">{p.khach}</span>}
      <span className="mt-1.5 block"><DangO p={p} gon /></span>
      <span className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-1"><NhanDuBao p={p} />
        <span className="so text-xs text-slate-600">{hanChu(p) || choChu(p)}</span></span>
      <TienDo p={p} className="mt-1.5" />
      {donViChu(p) && <span className="mt-1 block truncate text-xs text-slate-600">{donViChu(p)}</span>}
      <span className="mt-1 block truncate text-xs text-slate-500">{p.phu_trach || 'Chưa giao'}{p.phat_sinh_mo > 0 && ` · ${p.phat_sinh_mo} phát sinh mở`}</span>
    </Link>
  );
}
