/**
 * Khối giai đoạn + lịch 7 ngày — từ 17/12 (D5) nằm trong tab Tiến độ; "Hồ sơ liên thông" bỏ vì trùng "Ai đang làm gì" ở đầu trang.
 * Trước là tab Tổng quan của Chi tiết dự án (285; 403: dải 5 giai đoạn mỗi phần). % hoàn thành và các ô đếm việc / phát sinh chuyển lên dải Tình trạng
 * và tab Điều khiển (docs/29). Còn: ngày lắp, ngày hoàn thiện (lắp − 2) và dải quy định 7 ngày (280), hồ sơ liên thông = các thẻ của chuỗi (đơn vị, cột, tiếp nhận, ngày giao).
 */
import clsx from 'clsx';
import { CalendarClock, CheckCircle2 } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { quyDinh7Ngay } from '../../../lib/keHoachSx';
import { O, TieuDeThe } from '../../hoSo/TheHoSo';
import DaiGiaiDoan from './DaiGiaiDoan';

const dm = (iso) => (iso ? `${iso.slice(8, 10)}/${iso.slice(5, 7)}` : '');

export default function TabTongQuan({ d }) {
  const hom = homNay();
  const ngayLap = d.deal.ngay_lap;
  const q7 = quyDinh7Ngay(ngayLap, null);
  const con = ngayLap ? Math.round((new Date(`${ngayLap}T00:00`) - new Date(`${hom}T00:00`)) / 864e5) : null;
  return (
    <div className="space-y-6">
      <DaiGiaiDoan d={d} />

      <section className="the p-5 sm:p-6">
        <TieuDeThe icon={CalendarClock} phu="Tính lùi từ ngày lắp: giao hàng trước 1 ngày, hoàn thiện trước 2 ngày">Lịch lắp và quy định 7 ngày</TieuDeThe>
        {!ngayLap ? <p className="py-6 text-center text-[13px] text-slate-500">Dự án chưa có ngày lắp. Đặt ngày lắp ở nút Kế hoạch SX & VC/LĐ.</p> : <>
          <div className="grid gap-3 sm:grid-cols-3">
            <O nhan="Ngày lắp">{ngayVN(ngayLap)}{d.deal.gio_lap && ` · ${d.deal.gio_lap}`}{d.deal.so_ngay_lap > 1 && ` · ${d.deal.so_ngay_lap} ngày`}</O>
            <O nhan="Ngày hoàn thiện sản xuất">{ngayVN(q7.hoanThanh)}</O>
            <O nhan="Còn tới ngày lắp">{con > 0 ? `${con} ngày` : con === 0 ? 'Hôm nay' : <span className="text-rose-600">Đã qua {-con} ngày</span>}</O>
          </div>
          <ol className="mt-4 grid grid-cols-2 gap-2 sm:grid-cols-5" aria-label="Các mốc theo quy định 7 ngày">
            {q7.buoc.map((b) => {
              const dang = (!b.tu || b.tu <= hom) && hom <= b.den;
              const qua = b.den < hom;
              return (
                <li key={b.ten} aria-current={dang ? 'step' : undefined}
                  className={clsx('rounded-lg border px-3 py-2', dang ? 'border-accent-600 bg-accent-50' : qua ? 'border-slate-200 bg-slate-50 text-slate-500' : 'border-slate-200 bg-white')}>
                  <div className="flex items-center gap-1 text-[13px] font-semibold">{qua && <CheckCircle2 className="size-3.5" aria-hidden />}{b.ten}</div>
                  <div className="so text-xs text-slate-500">{b.tu && b.tu !== b.den ? `${dm(b.tu)} – ${dm(b.den)}` : b.tu ? dm(b.den) : `đến ${dm(b.den)}`}{dang && ' · hôm nay'}</div>
                </li>);
            })}
          </ol>
        </>}
      </section>
    </div>
  );
}
