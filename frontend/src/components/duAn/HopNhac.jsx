/**
 * Hộp "Nhắc" (404): gửi thông báo cho phụ trách một thẻ của dự án, kèm lời nhắn tuỳ chọn. Sale của deal nhắc được cả thẻ Sản xuất / Lắp đặt
 * công ty khác (nhac_chuoi kiểm quyền). Dùng ở dải giai đoạn của trang dự án và mục "Cần xử lý hôm nay".
 */
import { useState } from 'react';
import { BellRing, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';

export function NutNhac({ id, ten, nho, nhoGon, chu }) {   // chu: chữ trên nút thay "Nhắc" (vd. "Nhắc nhận lệnh")
  const [mo, setMo] = useState(false);
  const [xong, setXong] = useState(false);
  return <>
    <button type="button" onClick={() => setMo(true)} title={`Nhắc phụ trách ${ten}`}
      className={nho ? 'flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline' : nhoGon ? 'nut nut-phu !h-8 shrink-0 !px-2.5 text-xs' : 'nut nut-phu !h-9 shrink-0 text-[13px]'}>
      <BellRing className="size-3.5" aria-hidden />{xong ? 'Đã nhắc' : chu || 'Nhắc'}</button>
    {mo && <HopNhac id={id} ten={ten} dong={() => setMo(false)} daGui={() => { setXong(true); setMo(false); }} />}
  </>;
}

function HopNhac({ id, ten, dong, daGui }) {
  const [loi, setLoi] = useState('');
  const [nhan, setNhan] = useState('');
  const [dangGui, setDangGui] = useState(false);
  async function gui() {
    setDangGui(true); setLoi('');
    try { await api.post(`/ban-ghi/${id}/nhac-chuoi`, { loi_nhan: nhan.trim() || undefined }); daGui(); }
    catch (e) { setLoi(loiCua(e)); } finally { setDangGui(false); }
  }
  return (
    <HopThoai tieuDe="Nhắc phụ trách thẻ" moTa={`Gửi thông báo cho người phụ trách ${ten}. Tin có tên bạn, tên dự án, hạn thẻ và lời nhắn.`} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={dangGui} data-huong-dan="gui-nhac-chuoi" className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Gửi nhắc</button></>}>
      <div className="space-y-3">
        <label className="block"><span className="nhan-truong">Lời nhắn (không bắt buộc)</span>
          <textarea value={nhan} onChange={(e) => setNhan(e.target.value)} maxLength={300} rows={3} className="o-nhap !h-auto py-2"
            placeholder="VD: Khách hỏi tiến độ, cố xong trước thứ Sáu giúp em" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}
