/**
 * Ngày + giờ lấy hàng của thẻ Lắp đặt (470): chọn xong bấm Lưu (không lưu ngay khi chọn); lịch đã hẹn mà đổi thì ghi lý do.
 * Một lần lưu = một tin cho xưởng, Sale, phụ trách và người trong đội (SQL gộp tin nếu đổi lại trong lúc họ chưa đọc). Logic: lib/lapDat.js.
 * oGio(gio, doi): ô giờ riêng (vd. nút Sáng / Chiều ở Kế hoạch SX & VC/LĐ); mặc định ô giờ thường.
 */
import { useEffect, useState } from 'react';
import { Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { canLyDoGiao, daDoiGiao, thanLichGiao } from '../../../lib/lapDat';
import { BaoLoi } from '../../HuyHieu';
import ONgay from '../../ONgay';

export default function OLichGiao({ the, xong, oGio, nho }) {
  const goc = { ngay: the.ngay_giao || '', gio: the.gio_giao?.slice(0, 5) || '' };
  const [f, setF] = useState(goc);
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { setF({ ngay: the.ngay_giao || '', gio: the.gio_giao?.slice(0, 5) || '' }); setLy(''); setLoi(''); }, [the.id, the.ngay_giao, the.gio_giao]);
  const doi = daDoiGiao(the, f);
  const canLy = canLyDoGiao(the, f);
  const huy = () => { setF(goc); setLy(''); setLoi(''); };
  const luu = async () => {
    setDang(true); setLoi('');
    try { await api.put(`/ban-ghi/${the.id}/lich-giao`, thanLichGiao(f, canLy ? ly : '')); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  const cao = nho ? '!h-9' : '';
  return (
    <div className="space-y-2" data-huong-dan="ngay-giao">
      <div className="grid grid-cols-2 gap-2">
        <label className="block"><span className="nhan-truong">Ngày lấy hàng</span>
          <ONgay value={f.ngay} disabled={dang} className={`o-nhap ${cao}`} aria-label="Ngày lấy hàng" onChange={(e) => setF((x) => ({ ...x, ngay: e.target.value || '' }))} /></label>
        <div><span className="nhan-truong">Giờ lấy hàng</span>
          {oGio ? oGio(f.gio, (g) => setF((x) => ({ ...x, gio: g || '' })))
            : <input type="time" value={f.gio} disabled={dang} className={`o-nhap so ${cao}`} aria-label="Giờ lấy hàng" onChange={(e) => setF((x) => ({ ...x, gio: e.target.value }))} />}</div>
      </div>
      {doi && <>
        {canLy && <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className={`o-nhap ${cao}`} aria-label="Lý do đổi lịch lấy hàng"
          placeholder="Lý do đổi lịch đã hẹn * (xe bận, xưởng xong trễ…)" />}
        <div className="flex justify-end gap-2">
          <button type="button" onClick={huy} disabled={dang} className="nut nut-phu !h-9 text-[13px]">Huỷ</button>
          <button type="button" onClick={luu} disabled={dang || (!f.ngay && !!the.ngay_giao) || (canLy && ly.trim().length < 3)} data-huong-dan="luu-lich-giao" className="nut nut-chinh !h-9 text-[13px]">
            {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu lịch lấy hàng</button>
        </div>
      </>}
      <p className="text-xs text-slate-500">Bấm Lưu mới ghi. Đổi lịch đã hẹn thì ghi lý do; xưởng, Sale, phụ trách và người trong đội được báo.</p>
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
