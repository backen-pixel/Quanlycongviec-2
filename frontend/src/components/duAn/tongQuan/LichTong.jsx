/**
 * Tổng quan dự án — Lịch tổng (docs/23 A5; phần lich của tong_quan_erp, 288): 35 ngày tới, mỗi ngày số dự án hoàn thiện sản xuất (SX),
 * lấy hàng (Lấy), lắp (Lắp). Hai kiểu xem: 7 ngày / 5 tuần. Bấm một ngày có việc → onChonNgay(ngay, idDuAn[]) để trang lọc danh sách dự án.
 * Ngày dồn nhiều việc tô cam (kèm chữ "Dồn" cho máy đọc màn hình). Số nào người xem không có quyền (null) thì không vẽ.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { CalendarDays } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { KhungKhoi } from './khoiGop';
import useTongQuanErp, { phanCua } from './useTongQuanErp';

const THU = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
// thứ trong tuần của 'yyyy-mm-dd', 0 = thứ Hai (tính theo UTC để không lệch múi giờ máy)
const thuCua = (ngay) => (new Date(`${ngay}T00:00:00Z`).getUTCDay() + 6) % 7;
const MUC = [['xong_sx', 'SX', 'text-accent-700'], ['lay_hang', 'Lấy', 'text-amber-700'], ['lap', 'Lắp', 'text-emerald-700']];

// shortcut: ngưỡng "dồn việc" mặc định 5 dự án / ngày, truyền qua prop; chuyển sang cấu hình công ty khi có bảng ngưỡng (docs/23 mục 4)
export default function LichTong({ congTyId, onChonNgay, nguongDon = 5 }) {
  const lich = phanCua(useTongQuanErp(congTyId), 'lich');
  const [thang, setThang] = useState(false);
  const [chon, setChon] = useState('');
  // không có quyền với cả Sản xuất lẫn Giao – lắp (mọi số null) → ẩn hẳn
  const d = Array.isArray(lich) && lich.every((n) => MUC.every(([k]) => n[k] == null)) ? null : lich;
  return (
    <KhungKhoi icon={CalendarDays} tieuDe="Lịch tổng" d={d} phu={() => 'số dự án hoàn thiện sản xuất · lấy hàng · lắp'}>
      {(ds) => {
        const ngay = thang ? ds : ds.slice(0, 7);
        return (
          <>
            <div className="mb-2 flex gap-1" role="group" aria-label="Kiểu xem lịch">
              {[[false, '7 ngày'], [true, '5 tuần']].map(([v, ten]) => (
                <button key={ten} type="button" aria-pressed={thang === v} onClick={() => setThang(v)}
                  className={clsx('rounded px-2.5 py-1 text-xs font-semibold', thang === v ? 'bg-navy-900 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200')}>{ten}</button>))}
            </div>
            <div className="max-md:-mx-1 max-md:overflow-x-auto max-md:px-1"><div className="grid grid-cols-7 gap-1 max-md:min-w-[30rem]">
              {thang && THU.map((t) => <div key={t} className="nhan-nho text-center">{t}</div>)}
              {thang && Array.from({ length: thuCua(ds[0].ngay) }, (_, i) => <div key={`trong-${i}`} aria-hidden />)}
              {ngay.map((n, i) => {
                const tong = MUC.reduce((a, [k]) => a + (n[k] || 0), 0);
                const don = tong >= nguongDon;
                const nhan = `${thang ? '' : `${THU[thuCua(n.ngay)]} `}${ngayVN(n.ngay).slice(0, 5)}`;
                const trong = (
                  <>
                    <span className={clsx('block text-[11px] font-semibold', i === 0 ? 'text-accent-700' : 'text-slate-500')}>{i === 0 ? 'Hôm nay' : nhan}</span>
                    {MUC.map(([k, ten, mau]) => n[k] > 0 && (
                      <span key={k} className={clsx('block text-[11px] font-semibold leading-4', mau)}>{ten} <span className="so">{n[k]}</span></span>))}
                    {don && <span className="block text-[11px] font-bold text-amber-800">Dồn việc</span>}
                  </>);
                const khung = clsx('min-h-14 rounded-lg px-1.5 py-1 text-left', don ? 'bg-amber-100' : 'bg-slate-50', chon === n.ngay && 'ring-2 ring-accent-500');
                return tong > 0
                  ? <button key={n.ngay} type="button" className={clsx(khung, 'transition hover:bg-slate-100')} aria-pressed={chon === n.ngay}
                      title={`${ngayVN(n.ngay)}: ${tong} việc${don ? ' — dồn việc' : ''}`}
                      onClick={() => { const bo = chon === n.ngay; setChon(bo ? '' : n.ngay); onChonNgay?.(bo ? null : n.ngay, bo ? [] : n.du_an); }}>{trong}</button>
                  : <div key={n.ngay} className={khung}>{trong}</div>;
              })}
            </div></div>
          </>);
      }}
    </KhungKhoi>
  );
}
