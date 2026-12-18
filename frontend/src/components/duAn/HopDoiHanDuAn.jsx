/**
 * Hộp đổi hạn đang chạy của MỘT dự án khi kéo thẻ sang cột khác ở kiểu xem Hạn (Tổng quan dự án, pkmax-bit 16/12):
 *   · Đang ở Sản xuất → ngày xưởng xong của lệnh Sản xuất đang mở: người có quyền xếp lệnh thì đổi thẳng (615, bắt lý do, báo Sale);
 *     không có quyền (Sale / PM) → tự gửi "Đề nghị xếp lại lệnh" cho xưởng duyệt (612) với cùng ngày và lý do.
 *   · Đang ở Lắp đặt → ngày lắp của deal: người giữ deal đổi thẳng (416, lý do + bên gây trễ khi dời muộn);
 *     không có quyền → tự gửi "Xin dời ngày lắp" (415) cho Sale duyệt.
 *   Quyền do hàm SQL quyết; hộp chỉ chọn đường theo lỗi 403. Không có thẻ đang mở phù hợp → báo, không làm gì.
 */
import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';
import HopGiaHan from '../module/HopGiaHan';
import ONgay from '../ONgay';

const moCua = (p, ma) => (p.the || []).find((x) => x.module_ma === ma && !x.ket_thuc_luc);
const cam = (e) => e?.response?.status === 403;

export default function HopDoiHanDuAn({ p, moi: moiDau, dong, xong }) {
  const [moi, setMoi] = useState(moiDau);
  const [ly, setLy] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const sx = moCua(p, 'san_xuat'); const ld = moCua(p, 'ldvc');
  const cu = p.han_dang_chay;
  const oNgay = (nhan) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <ONgay value={moi} min={homNay()} onChange={(e) => setMoi(e.target.value)} className="o-nhap" aria-label={nhan} /></label>);

  if (p.chang === 'ldvc') {
    return (
      <HopGiaHan cu={p.ngay_lap || cu} moi={moi} tieuDe={`Dời ngày lắp #${p.so}`} nut="Lưu ngày lắp" chan={!moi || moi === (p.ngay_lap || cu)} dong={dong}
        luu={async (x) => {
          try { await api.put(`/ban-ghi/${p.id}/ngay-lap`, { ngay_lap: moi, ...x }); xong(`Đã dời ngày lắp #${p.so} sang ${ngayVN(moi)}.`); return ''; } catch (e) {
            if (!cam(e) || !ld) return loiCua(e);
            try { await api.post('/han/de-nghi', { ban_ghi_id: ld.id, han_moi: moi, ...x }); xong(`Bạn không tự đổi được ngày lắp #${p.so} — đã gửi đề nghị dời sang ${ngayVN(moi)} cho Sale duyệt.`); return ''; }
            catch (e2) { return loiCua(e2); }
          }
        }}>
        {oNgay('Ngày lắp mới *')}
      </HopGiaHan>);
  }

  const luuSx = async () => {
    setDang(true); setLoi('');
    try { await api.put(`/ban-ghi/${sx.id}/ngay-xong`, { ngay: moi, ly_do: ly.trim() }); xong(`Đã đổi ngày xưởng xong #${p.so} sang ${ngayVN(moi)}; Sale được báo.`); }
    catch (e) {
      if (!cam(e)) { setLoi(loiCua(e)); setDang(false); return; }
      try { await api.post('/han/de-nghi-xep-lenh', { ban_ghi_id: sx.id, ngay: moi, ly_do: ly.trim() }); xong(`Bạn không xếp lệnh xưởng được — đã gửi đề nghị xếp lại ngày xong #${p.so} sang ${ngayVN(moi)} cho xưởng duyệt.`); }
      catch (e2) { setLoi(loiCua(e2)); setDang(false); }
    }
  };
  return (
    <HopThoai tieuDe={`Đổi ngày xưởng xong #${p.so}`} moTa={sx ? `${cu ? ngayVN(cu) : 'chưa xếp'} → ${moi ? ngayVN(moi) : '…'}` : null} dong={dong}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        {sx && <button type="button" onClick={luuSx} disabled={!moi || moi === cu || ly.trim().length < 3 || dang} className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button>}</>}>
      {!sx ? <p className="text-[13px] text-slate-600">Dự án chưa có lệnh Sản xuất đang mở — đổi hạn trong trang dự án.</p> : (
        <div className="space-y-3">
          <p className="text-[13px] text-slate-600">Lệnh xưởng {sx.module} #{sx.so}. Không có quyền xếp lệnh thì phần mềm gửi đề nghị cho xưởng duyệt.</p>
          {oNgay('Ngày xưởng xong mới *')}
          <label className="block"><span className="nhan-truong">Lý do *</span>
            <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Vd: khách xin lấy hàng sớm" className="o-nhap" autoFocus /></label>
          <BaoLoi>{loi}</BaoLoi>
        </div>)}
    </HopThoai>
  );
}
