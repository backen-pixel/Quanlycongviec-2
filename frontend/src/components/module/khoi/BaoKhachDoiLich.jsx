/** 17 (bai-hoc.md 5.1, ca 5): sau khi dời ngày lắp, Sale có sẵn mẫu tin báo khách — sửa, chép, tự gửi (Zalo / gọi điện).
 *  C-38: Sale cũng tự mở khung này ("Ghi đã báo khách") sau khi đổi ngày lấy hàng, sự cố công trình… để ghi lại đã báo: việc gì, lúc nào, kênh nào, nội dung.
 *  Hệ thống KHÔNG gửi khách. "Đã báo khách" ghi một dòng vào dòng thời gian deal. */
import { useState } from 'react';
import { Check, Loader2, MessageSquareShare } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { tinDoiLich } from '../../../lib/lichLap';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';
import NutChep from '../../NutChep';

const KENH = [['zalo', 'Zalo'], ['goi_dien', 'Gọi điện'], ['gap_mat', 'Gặp mặt'], ['email', 'Email'], ['ghi_chu', 'Tin nhắn khác']];
const VIEC = [['doi_lich_lap', 'Dời lịch lắp'], ['doi_lay_hang', 'Đổi ngày lấy hàng'], ['su_co', 'Sự cố công trình'], ['khac', 'Việc khác']];
const ten = (ds, k) => ds.find(([x]) => x === k)[1];
// giờ máy hiện tại dạng "YYYY-MM-DDTHH:mm" cho ô datetime-local
const bayGio = () => { const d = new Date(); d.setMinutes(d.getMinutes() - d.getTimezoneOffset()); return d.toISOString().slice(0, 16); };

/** cu / moi có (vừa dời ngày lắp) → tin soạn sẵn; không có (bấm "Ghi đã báo khách") → chọn việc, tự ghi nội dung. */
export default function BaoKhachDoiLich({ the, khach, cu, moi, dong, xong }) {
  const doiLich = moi !== undefined;
  const [viec, setViec] = useState(doiLich ? 'doi_lich_lap' : 'doi_lay_hang');
  const [tin, setTin] = useState(() => (doiLich ? tinDoiLich({ khach, cu, moi }) : ''));
  const [kenh, setKenh] = useState('zalo');
  const [luc, setLuc] = useState(bayGio);
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  async function ghi() {
    setDang(true); setLoi('');
    const chiTiet = doiLich ? ` ${cu ? ngayVN(cu) : 'chưa hẹn'} → ${ngayVN(moi)}` : '';
    try {
      await api.post(`/ban-ghi/${the}/binh-luan/gui`, { loai: kenh,
        noi_dung: `Đã báo khách — ${ten(VIEC, viec)}${chiTiet} · lúc ${luc.slice(11, 16)} ${ngayVN(luc.slice(0, 10))} · qua ${ten(KENH, kenh)}: "${tin.trim()}"` });
      dong(); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mt-3 space-y-2 rounded-lg border border-accent-100 bg-accent-50/40 p-3" data-huong-dan="bao-khach-doi-lich">
      <p className="flex items-center gap-1.5 text-[13px] font-semibold text-slate-700"><MessageSquareShare className="size-4" aria-hidden />
        {doiLich ? 'Báo khách lịch mới' : 'Ghi đã báo khách'}</p>
      <p className="text-xs text-slate-500">Hệ thống không tự gửi. {doiLich ? 'Sửa tin nếu cần, chép rồi gửi khách; gửi xong' : 'Báo khách xong (Zalo, gọi điện…) thì'} bấm "Đã báo khách" để ghi lại.</p>
      <BaoLoi>{loi}</BaoLoi>
      {!doiLich && (
        <select value={viec} onChange={(e) => setViec(e.target.value)} className="o-nhap !h-9 text-[13px]" aria-label="Báo khách về việc">
          {VIEC.filter(([k]) => k !== 'doi_lich_lap').map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>)}
      <textarea value={tin} onChange={(e) => setTin(e.target.value)} rows={3} maxLength={1000} className="o-nhap !h-auto py-2 text-[13px]"
        aria-label="Nội dung đã báo khách" placeholder={doiLich ? undefined : 'Đã báo khách ngày lấy hàng đổi sang thứ Năm, khách đồng ý…'} />
      <div className="flex flex-wrap items-center gap-2">
        {doiLich && <NutChep chu={tin} />}
        <select value={kenh} onChange={(e) => setKenh(e.target.value)} className="o-nhap !h-9 !w-auto text-[13px]" aria-label="Đã báo qua">
          {KENH.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
        <input type="datetime-local" value={luc} max={bayGio()} onChange={(e) => setLuc(e.target.value)} className="o-nhap so !h-9 !w-auto text-[13px]" aria-label="Báo khách lúc" />
        <button onClick={ghi} disabled={dang || !tin.trim() || !luc} className="nut nut-chinh !h-9 text-[13px]">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Check className="size-4" aria-hidden />}Đã báo khách</button>
        <button onClick={dong} disabled={dang} className="nut nut-phu !h-9 text-[13px]">Để sau</button>
      </div>
    </div>
  );
}
