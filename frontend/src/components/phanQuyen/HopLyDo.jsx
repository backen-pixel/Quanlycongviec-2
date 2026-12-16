import { useState } from 'react';
import { loiCua } from '../../lib/api';
import { cauLoiGhi } from '../../lib/cuaGhi';
import { hopLeLyDo, LY_DO_TOI_DA, LY_DO_TOI_THIEU } from '../../lib/lenhGhi';
import { BaoLoi, HopThoai } from '../HuyHieu';
import DaiLech, { useLech } from './DaiLech';

/** Ô "Lý do thay đổi" bắt buộc (5–500 ký tự) — mọi lệnh ghi ma trận / vai trò / quyền riêng đều gửi kèm `ly_do` (K4). */
export function OLyDo({ value, onChange, autoFocus }) {
  return (
    <label className="block"><span className="nhan-truong">Lý do thay đổi *</span>
      <textarea autoFocus={autoFocus} rows={2} maxLength={LY_DO_TOI_DA} value={value} onChange={(e) => onChange(e.target.value)}
        placeholder={`Vì sao đổi? (từ ${LY_DO_TOI_THIEU} ký tự, lưu trong lịch sử — không ghi dữ liệu cá nhân)`} className="o-nhap !h-auto py-2" />
      <span className="so mt-1 block text-right text-xs text-slate-500">{value.trim().length} / {LY_DO_TOI_DA}</span></label>
  );
}

/**
 * Hộp xác nhận chỉ hỏi lý do: `gui(lyDo)` là hàm bất đồng bộ; ném lỗi thì hộp vẫn mở và báo lỗi (409 → dải "tải lại", giữ bản nháp).
 * Lỗi 503 / mất mạng báo "máy chủ bận, thử lại" (cauLoiGhi); bấm lại giữ request_id cũ (nhờ bộ nhớ ở nơi gọi).
 */
export default function HopLyDo({ tieuDe, moTa, nhanNut, nguy, dong, gui, taiLai, children }) {
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const lech = useLech(taiLai || (async () => {}));
  async function xacNhan() {
    setDang(true); setLoi(''); lech.xoa();
    try { await gui(ly.trim()); } catch (e) { if (!lech.bat(e)) setLoi(cauLoiGhi(e, loiCua)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={tieuDe} moTa={moTa} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={xacNhan} disabled={dang || !hopLeLyDo(ly)} className={nguy ? 'nut nut-chinh !bg-red-600' : 'nut nut-chinh'}>{dang ? 'Đang gửi…' : nhanNut}</button></>}>
      <div className="space-y-4">{children}<OLyDo autoFocus value={ly} onChange={setLy} /><DaiLech lech={lech} /><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}
