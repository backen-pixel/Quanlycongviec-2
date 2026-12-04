/** 17 (bai-hoc.md 5.1, ca 5): sau khi dời ngày lắp, Sale có sẵn mẫu tin báo khách — sửa, chép, tự gửi (Zalo / gọi điện).
 *  Hệ thống KHÔNG gửi khách. "Đã báo khách" ghi một dòng vào dòng thời gian deal (kênh + nội dung) để biết đã báo lúc nào. */
import { useState } from 'react';
import { Check, Loader2, MessageSquareShare } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { tinDoiLich } from '../../../lib/lichLap';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';
import NutChep from '../../NutChep';

const KENH = [['zalo', 'Zalo'], ['goi_dien', 'Gọi điện'], ['ghi_chu', 'Tin nhắn khác']];

export default function BaoKhachDoiLich({ the, khach, cu, moi, dong, xong }) {
  const [tin, setTin] = useState(() => tinDoiLich({ khach, cu, moi }));
  const [kenh, setKenh] = useState('zalo');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  async function ghi() {
    setDang(true); setLoi('');
    try {
      await api.post(`/ban-ghi/${the}/binh-luan/gui`, { loai: kenh,
        noi_dung: `Đã báo khách dời lịch lắp ${cu ? ngayVN(cu) : 'chưa hẹn'} → ${ngayVN(moi)} (${KENH.find(([k]) => k === kenh)[1]}): "${tin.trim()}"` });
      dong(); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mt-3 space-y-2 rounded-lg border border-accent-100 bg-accent-50/40 p-3" data-huong-dan="bao-khach-doi-lich">
      <p className="flex items-center gap-1.5 text-[13px] font-semibold text-slate-700"><MessageSquareShare className="size-4" aria-hidden />Báo khách lịch mới</p>
      <p className="text-xs text-slate-500">Hệ thống không tự gửi. Sửa tin nếu cần, chép rồi gửi khách; gửi xong bấm "Đã báo khách" để ghi lại.</p>
      <BaoLoi>{loi}</BaoLoi>
      <textarea value={tin} onChange={(e) => setTin(e.target.value)} rows={3} maxLength={1000} className="o-nhap !h-auto py-2 text-[13px]" aria-label="Tin báo khách" />
      <div className="flex flex-wrap items-center gap-2">
        <NutChep chu={tin} />
        <select value={kenh} onChange={(e) => setKenh(e.target.value)} className="o-nhap !h-9 !w-auto text-[13px]" aria-label="Đã báo qua">
          {KENH.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
        <button onClick={ghi} disabled={dang || !tin.trim()} className="nut nut-chinh !h-9 text-[13px]">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Check className="size-4" aria-hidden />}Đã báo khách</button>
        <button onClick={dong} disabled={dang} className="nut nut-phu !h-9 text-[13px]">Để sau</button>
      </div>
    </div>
  );
}
