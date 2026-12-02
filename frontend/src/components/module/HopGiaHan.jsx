/** Hộp "Gia hạn" (296, TT4): dời hạn chót đã có thì ghi bên gây trễ + lý do, vào nhật ký thẻ (QLCV1 bắt lý do mỗi lần dời hạn).
 *  405: cả bỏ hạn (moi = null: hỏi bên gây trễ) và kéo sớm hạn (chỉ hỏi lý do, không gửi bên).
 *  luu({ ly_do, ben_tre }) trả chuỗi lỗi hoặc rỗng khi xong. */
import { useState } from 'react';
import { CalendarClock, Loader2 } from 'lucide-react';
import { ngayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';

const BEN = [['khach', 'Khách'], ['noi_bo', 'Nội bộ'], ['ben_thu_ba', 'Bên thứ ba']];

export default function HopGiaHan({ cu, moi, dong, luu }) {
  const [ben, setBen] = useState('khach');
  const [ly, setLy] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const som = moi && cu && moi < cu;   // kéo sớm: không có bên gây trễ
  const tieuDe = !moi ? 'Bỏ hạn' : som ? 'Kéo sớm hạn' : 'Gia hạn';
  const ok = async () => {
    setDang(true); setLoi('');
    const l = await luu({ ly_do: ly.trim(), ...(!som && { ben_tre: ben }) });
    if (l) { setLoi(l); setDang(false); }
  };
  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={tieuDe} moTa={moi ? `Hạn ${ngayVN(cu)} → ${ngayVN(moi)}` : `Bỏ hạn ${ngayVN(cu)}`} dong={dong}
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={ok} disabled={ly.trim().length < 3 || dang} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}{tieuDe}</button></>}>
        <div className="space-y-3">
          {!som && <fieldset><legend className="nhan-truong">Bên gây trễ *</legend>
            <div className="flex flex-wrap gap-2">{BEN.map(([k, t]) => (
              <label key={k} className="flex items-center gap-1.5 text-sm"><input type="radio" name="ben_tre" checked={ben === k} onChange={() => setBen(k)} />{t}</label>))}</div>
          </fieldset>}
          <label className="block"><span className="nhan-truong">Lý do *</span>
            <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Vd: khách chưa duyệt bản vẽ" className="o-nhap" autoFocus /></label>
        </div>
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>
    </div>
  );
}
