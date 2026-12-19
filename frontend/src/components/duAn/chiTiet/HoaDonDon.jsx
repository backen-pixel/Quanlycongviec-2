/**
 * Khối "Hoá đơn của đơn" ở tab Tiền (docs/36 D5, 17/12): danh sách hoá đơn của deal (ds_chung_tu_ban_ghi — hàm tự kiểm quyền và ghi nhật ký xem),
 * mỗi hoá đơn còn nợ có nút "Ghi khoản thu" mở trang hoá đơn (nơi ghi khoản thu đang có — không thêm đường ghi tiền mới).
 * Đầu khối: "Lập hoá đơn, lịch thanh toán" mở ngăn thẻ deal (khối Chứng từ). Không có quyền (403) / lỗi → ẩn khối, tab vẫn hiện phần còn lại.
 */
import { Link } from 'react-router-dom';
import { ReceiptText, Wallet } from 'lucide-react';
import { ngayVN, tienVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { useLay } from './chung';

const TT = { chua_thu: ['Chưa thu', 'vang'], thu_mot_phan: ['Thu một phần', 'lam'], da_thu: ['Đã thu đủ', 'xanh'], huy: ['Đã huỷ', 'xam'] };

export default function HoaDonDon({ d, moThe }) {
  const c = useLay(`/chung-tu/ban-ghi/${d.deal.id}`);
  if (c.loi) return null;
  const ds = (c.data?.chung_tu || []).filter((x) => x.loai === 'hoa_don');
  return (
    <section className="the p-4 sm:p-5" aria-label="Hoá đơn của đơn" data-huong-dan="hoa-don-cua-don">
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <h2 className="flex-1 text-lg font-semibold">Hoá đơn</h2>
        {d.deal.mo_duoc && moThe && <button type="button" onClick={() => moThe(d.deal)} title="Mở thẻ deal — khối Chứng từ ở cột Thông tin"
          className="nut nut-phu !h-9 text-[13px]"><ReceiptText className="size-4" aria-hidden />Lập hoá đơn, lịch thanh toán</button>}
      </div>
      {!c.data ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" />
        : !ds.length ? <p className="py-3 text-[13px] text-slate-500">Deal chưa có hoá đơn. Khoản thu ghi trên hoá đơn, nên phải lập hoá đơn trước.</p> : (
          <ul className="divide-y divide-slate-100">
            {ds.map((x) => { const [tt, mau] = TT[x.trang_thai] || [x.trang_thai, 'xam']; return (
              <li key={x.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2.5 text-[13px]">
                <Link to={`/modules/crm/docs/${x.id}`} className="so font-semibold text-accent-700 hover:underline">{x.ma}</Link>
                <span className="so text-slate-500">{ngayVN(x.ngay)}{x.han && ` · hạn ${ngayVN(x.han)}`}</span>
                <span className="flex-1" />
                <span className="so text-slate-600">{tienVN(x.tong_tien)}</span>
                {x.con_no > 0 && <span className="so font-semibold text-amber-700">còn {tienVN(x.con_no)}</span>}
                <Nhan mau={mau}>{tt}</Nhan>
                {x.con_no > 0 && <Link to={`/modules/crm/docs/${x.id}`} className="nut nut-phu !h-8 shrink-0 !px-2.5 text-xs"><Wallet className="size-3.5" aria-hidden />Ghi khoản thu</Link>}
              </li>); })}
          </ul>)}
    </section>
  );
}
