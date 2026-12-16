/** 505 (C-14): tạm dừng lệnh ở deal — chờ cọc / khách hoãn / khách bớt hạng mục / khách báo huỷ. Thẻ Sản xuất / Lắp đặt CÙNG CÔNG TY
 *  khoá theo (không chuyển cột trừ sang Huỷ, không thêm vật tư; vật tư chờ mua → tạm dừng); quản đốc, điều phối, phụ trách thẻ, người mua được báo.
 *  Mở lại bắt lý do. Thẻ ở công ty khác: chưa khoá (TRÌNH anh Hùng). */
import { useState } from 'react';
import { Loader2, PauseCircle, PlayCircle } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { lyDoDung, useCanhBao } from '../NhanCanhBao';

const LY_DO = [['cho_coc', 'Chờ cọc'], ['khach_hoan', 'Khách hoãn'], ['bot', 'Khách bớt hạng mục'], ['huy', 'Khách báo huỷ']];

/** nutKhac: nút đứng cùng hàng (khối deal đặt "Ghi đã báo khách"). */
export default function TamDungLenh({ deal, duocSua, nutKhac }) {
  const [lan, setLan] = useState(0);
  const dung = useCanhBao([deal], true, lan)[deal]?.tam_dung;
  const [mo, setMo] = useState(false);
  const [lyDo, setLyDo] = useState('');
  const [ghi, setGhi] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dong = () => { setMo(false); setLyDo(''); setGhi(''); setLoi(''); };
  const gui = async () => {
    setDang(true); setLoi('');
    try {
      if (dung) await api.post(`/ban-ghi/${deal}/mo-lai`, { ly_do: ghi.trim() });
      else await api.post(`/ban-ghi/${deal}/tam-dung`, { ly_do: lyDo, ghi_chu: ghi.trim() || null });
      dong(); setLan((x) => x + 1);
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  if (!dung && !duocSua) return null;
  return (
    <div className="mt-3 space-y-2" data-huong-dan="tam-dung-lenh">
      {dung && <p role="status" className="rounded-lg bg-rose-50 px-2.5 py-2 text-xs text-rose-800">
        <b>Lệnh đang tạm dừng · {lyDoDung(dung)}</b> · {dung.nguoi || '—'} dừng lúc <span className="so">{gioNgayVN(dung.luc)}</span>.
        Thẻ Sản xuất / Lắp đặt cùng công ty không chuyển cột, không thêm vật tư.</p>}
      {duocSua && <div className="flex flex-wrap gap-2">{nutKhac}
        <button type="button" onClick={() => setMo(true)} className="nut nut-phu !h-9 text-[13px]">
          {dung ? <><PlayCircle className="size-4" aria-hidden />Mở lại lệnh</> : <><PauseCircle className="size-4" aria-hidden />Tạm dừng lệnh</>}</button></div>}
      {mo && (
        <HopThoai tieuDe={dung ? 'Mở lại lệnh' : 'Tạm dừng lệnh'} dong={dong}
          moTa={dung ? `Đang dừng: ${lyDoDung(dung)}` : 'Thẻ Sản xuất / Lắp đặt cùng công ty dừng theo; xưởng, điều phối, người mua được báo.'}
          chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
            <button type="button" onClick={gui} disabled={dang || (dung ? ghi.trim().length < 3 : !lyDo)} className="nut nut-chinh">
              {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{dung ? 'Mở lại' : 'Tạm dừng'}</button></>}>
          {!dung && (
            <fieldset className="mb-3">
              <legend className="nhan-truong">Lý do *</legend>
              <div className="grid grid-cols-2 gap-2 text-[13px]">
                {LY_DO.map(([ma, ten]) => (   // Stitch 197de1b9: chip 44 px, ô đang chọn viền xanh
                  <label key={ma} className="flex min-h-11 cursor-pointer items-center gap-2 rounded-lg border border-slate-200 px-3 has-[:checked]:border-accent-600 has-[:checked]:bg-accent-50 has-[:checked]:font-semibold">
                    <input type="radio" name="ly-do-dung" checked={lyDo === ma} onChange={() => setLyDo(ma)} className="size-4" />{ten}</label>))}
              </div>
            </fieldset>)}
          <label className="block text-[13px] font-medium">{dung ? 'Lý do mở lại *' : 'Ghi chú'}
            <textarea value={ghi} onChange={(e) => setGhi(e.target.value)} maxLength={500} rows={3} className="o-nhap mt-1 !h-auto py-2"
              placeholder={dung ? 'Kế toán báo đã nhận cọc…' : 'Khách hẹn thứ Hai chuyển cọc…'} /></label>
          <div className="mt-2"><BaoLoi>{loi}</BaoLoi></div>
        </HopThoai>)}
    </div>
  );
}
