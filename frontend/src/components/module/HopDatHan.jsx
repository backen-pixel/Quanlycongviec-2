/** Hộp "Đặt hạn cho thẻ" (241): giai đoạn bật "Bắt đặt hạn khi vào" mà thẻ chưa có hạn chót — đặt hạn (ngày + giờ, giờ không bắt buộc)
 *  rồi mới chuyển. Dùng ở chi tiết thẻ (thanh tiến trình) và Kanban (kéo thả). luu(ngay, gio) trả chuỗi lỗi hoặc rỗng khi xong. */
import { useState } from 'react';
import { CalendarClock, Loader2 } from 'lucide-react';
import ONgay from '../ONgay';
import { BaoLoi, HopThoai } from '../HuyHieu';

export default function HopDatHan({ buoc, han, gio, dong, luu }) {
  const [ngay, setNgay] = useState(han || '');
  const [g, setG] = useState(gio?.slice(0, 5) || '');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const ok = async () => {
    setDang(true); setLoi('');
    const l = await luu(ngay, g || null);
    if (l) { setLoi(l); setDang(false); }
  };
  return (
    // Esc chỉ đóng hộp này, không đóng ngăn chi tiết thẻ phía sau
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe="Đặt hạn cho thẻ" moTa={`Giai đoạn "${buoc.ten}" bắt đặt hạn chót trước khi chuyển thẻ vào.`} dong={dong}
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={ok} disabled={!ngay || dang} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}Lưu hạn và chuyển</button></>}>
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Hạn chót *</span>
            <ONgay value={ngay} onChange={(e) => setNgay(e.target.value)} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Giờ</span>
            <input type="time" value={g} onChange={(e) => setG(e.target.value)} disabled={!ngay} className="o-nhap so" />
            <span className="mt-1 block text-xs text-slate-500">Bỏ trống = cả ngày</span></label>
        </div>
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>
    </div>
  );
}
