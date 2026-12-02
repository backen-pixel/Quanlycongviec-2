/**
 * Tab Tổng quan của Chi tiết dự án (285; 403: dải 5 giai đoạn mỗi phần): % hoàn thành theo 7 chặng (5.6, như danh sách) kèm việc xong / tổng việc của các thẻ mình xem được,
 * ngày lắp, ngày hoàn thiện (lắp − 2) và dải quy định 7 ngày (280), hồ sơ liên thông = các thẻ của chuỗi (đơn vị, cột, tiếp nhận, ngày giao).
 */
import clsx from 'clsx';
import { AlarmClockOff, CalendarClock, CheckCircle2, Inbox, Link2, ListChecks, OctagonAlert, Wrench } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { quyDinh7Ngay } from '../../../lib/keHoachSx';
import { CACH_TINH_HOAN_THANH, CHANG7, phanTramHoanThanh } from '../../../lib/duAn';
import { chang7ChiTiet } from '../../../lib/duAnChiTiet';
import { Nhan, TheSo } from '../../HuyHieu';
import { O, TieuDeThe } from '../../hoSo/TheHoSo';
import { khoiCua, TenThe } from './chung';
import DaiGiaiDoan from './DaiGiaiDoan';

const dm = (iso) => (iso ? `${iso.slice(8, 10)}/${iso.slice(5, 7)}` : '');

export default function TabTongQuan({ d }) {
  const hom = homNay();
  const xong = d.viec.filter((v) => v.xong).length;
  const tong = d.viec.length;
  const ngayLap = d.deal.ngay_lap;
  const q7 = quyDinh7Ngay(ngayLap, null);
  const con = ngayLap ? Math.round((new Date(`${ngayLap}T00:00`) - new Date(`${hom}T00:00`)) / 864e5) : null;
  return (
    <div className="space-y-6">
      <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        {/* 5.6: % hoàn thành theo 7 chặng — cùng cách tính với danh sách dự án */}
        <span title={CACH_TINH_HOAN_THANH}><TheSo nhan="Hoàn thành" so={phanTramHoanThanh(chang7ChiTiet(d))} donVi="%" icon={ListChecks} tong="lam"
          phu={`${CHANG7.find(([m]) => m === chang7ChiTiet(d))[1]} · ${tong ? `${xong} / ${tong} việc xong` : 'chưa có việc'}`} /></span>
        <TheSo nhan="Việc đang chặn" so={d.viec.filter((v) => v.dang_chan).length} icon={OctagonAlert} tong="do" phu="Chặn chuyển cột" />
        <TheSo nhan="Việc quá hạn" so={d.viec.filter((v) => !v.xong && v.han && v.han < hom).length} icon={AlarmClockOff} tong="vang" />
        <TheSo nhan="Phát sinh mở" so={d.phat_sinh.filter((p) => p.kieu === 'viec' && !p.xong).length} icon={Wrench} tong="tim" />
      </div>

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

      <section className="the p-5 sm:p-6">
        <TieuDeThe icon={Link2} phu="Các thẻ nối với deal này qua bàn giao">Hồ sơ liên thông</TieuDeThe>
        <ul className="divide-y divide-slate-100">
          {khoiCua(d).flatMap((k) => k.the.map((x) => (
            <li key={x.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2.5 text-[13px]">
              <span className="flex w-24 shrink-0 items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</span>
              <span className="min-w-0 flex-1 basis-48 truncate"><TenThe x={x} /></span>
              <span className="text-slate-600">{x.cong_ty}</span>
              {x.buoc && <Nhan mau={x.buoc_loai === 'thang' ? 'xanh' : x.buoc_loai === 'huy' ? 'do' : 'lam'}>{x.buoc}</Nhan>}
              {k.ma !== 'crm' && (x.tiep_nhan_luc
                ? <span className="flex items-center gap-1 text-emerald-700"><CheckCircle2 className="size-3.5" aria-hidden />Đã tiếp nhận</span>
                : <span className="flex items-center gap-1 text-amber-700"><Inbox className="size-3.5" aria-hidden />Chờ tiếp nhận</span>)}
              {k.ma === 'ldvc' && <span className="text-slate-600">Lấy hàng: <span className="so">{x.ngay_giao ? `${ngayVN(x.ngay_giao)}${x.gio_giao ? ` · ${x.gio_giao.slice(0, 5)}` : ''}` : 'chưa đặt'}</span></span>}
              {x.han_chot && !x.ket_thuc_luc && <span className={clsx(x.qua_han ? 'font-semibold text-rose-600' : 'text-slate-600')}>{x.qua_han ? 'Quá hạn cột' : 'Hạn cột'}: <span className="so">{ngayVN(x.han_chot)}</span></span>}
            </li>)))}
        </ul>
      </section>
    </div>
  );
}
