/** Hộp "Gia hạn" (296, TT4): dời hạn chót đã có thì ghi bên gây trễ + lý do, vào nhật ký thẻ (QLCV1 bắt lý do mỗi lần dời hạn).
 *  405: cả bỏ hạn (moi = null: hỏi bên gây trễ) và kéo sớm hạn (chỉ hỏi lý do, không gửi bên).
 *  416 / 415: dùng lại cho dời ngày lắp và đề nghị đổi hạn — tieuDe đổi tên hộp, children hiện trên ô nhập (chọn ngày, xem trước ảnh hưởng),
 *  nut: chữ nút lưu. 417: goiY = lý do gợi ý khi chọn "Khách" (hạn chốt của khách quá hạn / chốt trễ) — bấm để điền.
 *  luu({ ly_do, ben_tre }) trả chuỗi lỗi hoặc rỗng khi xong. */
import { useState } from 'react';
import { AlertTriangle, CalendarClock, Loader2 } from 'lucide-react';
import { ngayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';

export const BEN = [['khach', 'Khách'], ['noi_bo', 'Nội bộ'], ['ben_thu_ba', 'Bên thứ ba']];

export default function HopGiaHan({ cu, moi, dong, luu, tieuDe: ten, children, nut, goiY = [], chan: khoa, ngayLap }) {   // ngayLap: thẻ Sản xuất — cảnh báo hạn mới sau ngày lắp (467)
  const [ben, setBen] = useState('');   // 465 (N15): không chọn sẵn — bắt người dùng chọn bên gây trễ
  const [ly, setLy] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const som = moi && cu && moi < cu;   // kéo sớm: không có bên gây trễ
  const tieuDe = ten || (!moi ? 'Bỏ hạn' : som ? 'Kéo sớm hạn' : 'Gia hạn');
  const ok = async () => {
    setDang(true); setLoi('');
    const l = await luu({ ly_do: ly.trim(), ...(!som && { ben_tre: ben }) });
    if (l) { setLoi(l); setDang(false); }
  };
  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={tieuDe} moTa={moi ? `${ten ? '' : 'Hạn '}${cu ? ngayVN(cu) : 'chưa có'} → ${ngayVN(moi)}` : cu ? `Bỏ ${ten ? '' : 'hạn '}${ngayVN(cu)}` : null} dong={dong}
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={ok} disabled={ly.trim().length < 3 || (!som && !ben) || dang || khoa} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}{nut || tieuDe}</button></>}>
        <div className="space-y-3">
          {children}
          {moi && ngayLap && moi > ngayLap && <p role="alert" className="flex items-start gap-1.5 rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-800">
            <AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />Hạn mới sau ngày lắp {ngayVN(ngayLap)}: xưởng xong muộn hơn ngày đội tới lắp. Vẫn lưu được; Sale được báo ngay.</p>}
          {!som && <fieldset><legend className="nhan-truong">Bên gây trễ *</legend>
            <div className="flex flex-wrap gap-2">{BEN.map(([k, t]) => (
              <label key={k} className="flex items-center gap-1.5 text-sm"><input type="radio" name="ben_tre" checked={ben === k} onChange={() => setBen(k)} />{t}</label>))}</div>
          </fieldset>}
          <label className="block"><span className="nhan-truong">Lý do *</span>
            <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Vd: khách chưa duyệt bản vẽ" className="o-nhap" autoFocus /></label>
          {(som || ben === 'khach') && goiY.length > 0 && (
            <div className="flex flex-wrap items-center gap-1.5 text-xs"><span className="text-slate-500">Khách chưa chốt đúng hạn:</span>
              {goiY.map((g) => <button key={g} type="button" onClick={() => setLy(g)} className="rounded-full bg-amber-50 px-2 py-0.5 font-medium text-amber-800 ring-1 ring-amber-200 hover:bg-amber-100">{g}</button>)}
            </div>)}
        </div>
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>
    </div>
  );
}
