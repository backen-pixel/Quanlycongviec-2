import { useState } from 'react';
import { Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import ONgay from '../ONgay';

/**
 * Thanh hành động hàng loạt của Danh sách (120): giao phụ trách, thêm người tham gia, chuyển giai đoạn, đặt hạn cho các thẻ đang chọn.
 * Một lệnh POST /ban-ghi/hang-loat; máy chủ kiểm quyền từng thẻ, trả số thành công / bị từ chối → báo qua xong({ tb, loi }).
 */
export default function ThanhHangLoat({ chon, nguoiDs, buoc, toiId, hoiLyDo, xong, boChon }) {
  const [dang, setDang] = useState(false);
  const [han, setHan] = useState('');
  async function lam(viec, du_lieu) {
    setDang(true);
    try {
      const { data } = await api.post('/ban-ghi/hang-loat', { ids: chon, viec, du_lieu });
      xong({
        tb: data.thanh_cong ? `Đã cập nhật ${data.thanh_cong} thẻ.` : '',
        loi: data.tu_choi ? `${data.tu_choi}/${chon.length} thẻ không đổi được: ${data.loi[0]?.loi}` : '',
      });
      setHan('');
    } catch (e) { xong({ tb: '', loi: loiCua(e) }); } finally { setDang(false); }
  }
  async function chuyen(id) {
    const g = buoc.find((x) => x.id === id);
    let ly_do;
    if (g.loai === 'huy') { ly_do = await hoiLyDo(`Lý do chuyển ${chon.length} thẻ sang "${g.ten}"`); if (!ly_do) return; }
    lam('buoc', { buoc_id: id, ...(ly_do && { ly_do }) });
  }
  const nguoi = nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}{n.id === toiId ? ' (tôi)' : ''}</option>);
  return (
    // bản vẽ 03 / m3: thanh navy nổi ở đáy, ô chọn trắng trên nền tối
    <div className="sticky bottom-3 z-10 mt-3 flex flex-wrap items-center gap-2 rounded-2xl bg-navy-900 px-4 py-2.5 text-white shadow-[0_20px_25px_-5px_rgba(15,23,42,.3)]" role="toolbar" aria-label="Thao tác hàng loạt">
      <span className="flex items-center gap-2 text-[13px] font-semibold"><span className="size-2 rounded-full bg-accent-400" aria-hidden />Đã chọn <span className="so">{chon.length}</span> thẻ</span>
      <select value="" disabled={dang} aria-label="Giao người phụ trách" data-huong-dan="giao-hang-loat" className="o-nhap !h-9 !w-auto text-[13px]"
        onChange={(e) => lam('phu_trach', { phu_trach_id: e.target.value === '-' ? null : e.target.value })}>
        <option value="" disabled>Giao cho…</option><option value="-">— Bỏ giao —</option>{nguoi}</select>
      <select value="" disabled={dang} aria-label="Thêm người tham gia" className="o-nhap !h-9 !w-auto text-[13px]"
        onChange={(e) => lam('tham_gia', { nguoi: [e.target.value] })}>
        <option value="" disabled>Thêm tham gia…</option>{nguoi}</select>
      <select value="" disabled={dang} aria-label="Chuyển giai đoạn" className="o-nhap !h-9 !w-auto text-[13px]" onChange={(e) => chuyen(e.target.value)}>
        <option value="" disabled>Chuyển giai đoạn…</option>
        {buoc.map((g) => <option key={g.id} value={g.id}>{g.ten}</option>)}</select>
      <span className="flex items-center gap-1.5">
        <ONgay value={han} onChange={(e) => setHan(e.target.value)} disabled={dang} aria-label="Hạn chót mới" className="o-nhap !h-9 !w-40 text-[13px]" />
        <button type="button" onClick={() => lam('han', { han_chot: han })} disabled={dang || !han} className="nut nut-phu">Đặt hạn</button>
      </span>
      {dang && <Loader2 className="size-4 animate-spin text-slate-300" aria-label="Đang lưu" />}
      <button type="button" onClick={boChon} className="ml-auto flex h-9 items-center gap-1.5 rounded-lg px-3 text-[13px] font-semibold text-slate-200 hover:bg-white/10"><X className="size-4" aria-hidden />Bỏ chọn</button>
    </div>
  );
}
