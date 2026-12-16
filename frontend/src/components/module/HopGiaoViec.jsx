import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';
import ONgay from '../ONgay';

const UU_TIEN = { thap: 'Thấp', thuong: 'Thường', cao: 'Cao' };

/** 255: giao một việc trên thẻ đã chọn — tên, người làm, hạn, giờ, ưu tiên, ghi chú (POST /ban-ghi/:id/viec). Dùng ở trang Giao việc và trang dự án (5.5). */
export default function HopGiaoViec({ the, nguoiDs, dong, xong }) {
  const [f, setF] = useState({ tieu_de: '', nguoi_lam_id: '', han: '', han_gio: '', uu_tien: 'thuong', mo_ta: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.value }));
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      await api.post(`/ban-ghi/${the.id}/viec`, { tieu_de: f.tieu_de.trim(), nguoi_lam_id: f.nguoi_lam_id || null, han: f.han || null,
        ...(f.han && f.han_gio && { han_gio: f.han_gio }), uu_tien: f.uu_tien, mo_ta: f.mo_ta.trim() || null });
      xong(f.tieu_de.trim());
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Giao việc" moTa={`#${the.so} · ${the.tieu_de}`} dong={dong} rong="max-w-lg"
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button form="giao-viec" disabled={dang || !f.tieu_de.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Giao việc</button></>}>
      <form id="giao-viec" onSubmit={gui} className="space-y-3">
        <BaoLoi>{loi}</BaoLoi>
        <label className="block"><span className="nhan-truong">Tên việc *</span>
          <input autoFocus value={f.tieu_de} onChange={dat('tieu_de')} maxLength={300} placeholder="Vd: Gọi lại khách chốt mẫu tủ" className="o-nhap" /></label>
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Người làm</span>
            <select value={f.nguoi_lam_id} onChange={dat('nguoi_lam_id')} className="o-nhap"><option value="">— Chưa giao —</option>
              {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Ưu tiên</span>
            <select value={f.uu_tien} onChange={dat('uu_tien')} className="o-nhap">{Object.entries(UU_TIEN).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Hạn</span><ONgay value={f.han} onChange={dat('han')} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Giờ (không bắt buộc)</span>
            <input type="time" value={f.han_gio} onChange={dat('han_gio')} disabled={!f.han} className="o-nhap" /></label>
        </div>
        <label className="block"><span className="nhan-truong">Ghi chú</span>
          <textarea value={f.mo_ta} onChange={dat('mo_ta')} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
      </form>
    </HopThoai>
  );
}
