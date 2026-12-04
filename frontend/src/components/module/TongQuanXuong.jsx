/**
 * Tổng quan xưởng (260, docs/18 1.6) — đặt trên Tổng quan chung của module Sản xuất.
 * Đếm từ danh sách thẻ đang có trên trang (lib/tongQuanXuong): chờ tiếp nhận, trễ hạn, sắp tới hạn (≤ 2 ngày), đúng hạn, xong tháng này,
 * theo phân loại, chờ vật tư (264); danh sách thẻ trễ (trễ lâu nhất trước) bấm để mở.
 */
import { AlarmClockOff, CalendarClock, CheckCircle2, Inbox, PackageSearch, ShieldCheck } from 'lucide-react';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { tomTatXuong } from '../../lib/tongQuanXuong';
import { Khoi } from './Khoi';
import { TheSo } from '../HuyHieu';

export default function TongQuanXuong({ ds, buoc, truongDs, onMo }) {
  if (!ds) return <div className="h-28 animate-pulse rounded-2xl bg-slate-100" />;
  const pl = truongDs.find((t) => t.ten === 'Phân loại');
  const k = tomTatXuong(ds, Object.fromEntries(buoc.map((b) => [b.id, b.loai])), pl?.id, homNay());
  const toiDa = Math.max(1, ...Object.values(k.phan_loai));
  return (
    <div className="space-y-4" aria-label="Tổng quan xưởng">
      <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-6">
        <TheSo nhan="Chờ tiếp nhận" so={k.cho_nhan} icon={Inbox} tong="vang" phu="lệnh từ bên bán chưa bấm Tiếp nhận" />
        <TheSo nhan="Trễ hạn" so={k.tre} icon={AlarmClockOff} tong="do" phu={`trên ${k.mo} thẻ đang làm`} />
        <TheSo nhan="Sắp tới hạn" so={k.sap_han} icon={CalendarClock} tong="tim" phu="trong 2 ngày tới" />
        <TheSo nhan="Đúng tiến độ" so={k.dung_han} icon={ShieldCheck} tong="lam" phu="còn hạn hoặc chưa đặt hạn" />
        <TheSo nhan="Chờ vật tư" so={k.cho_vat_tu} icon={PackageSearch} tong="lam" phu="thẻ còn vật tư chưa về" />
        <TheSo nhan="Xong tháng này" so={k.xong_thang} icon={CheckCircle2} tong="xanh" />
      </div>
      <div className="grid gap-4 xl:grid-cols-2">
        {pl && (
          <Khoi tieuDe="Đang làm theo phân loại" phu="Thẻ đang mở">
            <ul className="space-y-2.5">
              {Object.entries(k.phan_loai).sort((a, b) => b[1] - a[1]).map(([ten, so]) => (
                <li key={ten} className="flex items-center gap-3 text-[13px]">
                  <span className="w-32 shrink-0 truncate font-medium">{ten}</span>
                  <span className="h-2 flex-1 overflow-hidden rounded-full bg-slate-100"><span className="block h-full rounded-full bg-accent-600" style={{ width: `${(100 * so) / toiDa}%` }} /></span>
                  <b className="so w-8 text-right">{so}</b>
                </li>))}
              {!k.mo && <li className="text-[13px] text-slate-500">Chưa có thẻ đang làm.</li>}
            </ul>
          </Khoi>)}
        <Khoi tieuDe="Thẻ trễ hạn" phu="Trễ lâu nhất lên đầu">
          {k.ds_tre.length ? (
            <ul className="divide-y divide-slate-100">
              {k.ds_tre.slice(0, 8).map((b) => (
                <li key={b.id}>
                  <button type="button" onClick={() => onMo(b.id)} className="flex w-full items-center gap-3 py-2 text-left text-[13px] hover:bg-slate-50">
                    <span className="so w-10 shrink-0 text-slate-400">#{b.so}</span>
                    <span className="min-w-0 flex-1 truncate font-medium">{b.tieu_de}</span>
                    {pl && b.truong?.[pl.id] && <span className="shrink-0 text-xs text-slate-500">{b.truong[pl.id]}</span>}
                    <span className="so shrink-0 font-semibold text-rose-600">{ngayVN(b.han_chot)}</span>
                  </button>
                </li>))}
            </ul>
          ) : <p className="text-[13px] text-slate-500">Không có thẻ trễ hạn.</p>}
        </Khoi>
      </div>
    </div>
  );
}
