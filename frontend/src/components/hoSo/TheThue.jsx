import { useState } from 'react';
import { AlertTriangle, Eye, Loader2, Pencil, Plus, Receipt, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ngayVN, tienVN } from '../../lib/dinhDang';
import { CACH_TINH, QUAN_HE, VUNG, thangVN } from '../../lib/thue';
import { BaoLoi, HopThoai, Nhan } from '../HuyHieu';
import TinhThuThue from '../thue/TinhThuThue';
import { O, TieuDeThe } from './TheHoSo';
import ONgay from '../ONgay';

const NPT_TRONG = { ho_ten: '', quan_he: 'con', ngay_sinh: '', so_dinh_danh: '', giam_tru_tu: '', giam_tru_den: '', da_dang_ky: false, ghi_chu: '' };
// ô tháng (ONgay thang) dùng 'YYYY-MM'; DB lưu ngày
const thang = (d) => (d ? d.slice(0, 7) : '');
const ngayDau = (m) => (m ? `${m}-01` : '');

function SuaNpt({ nvId, npt, dong, xong }) {
  const [f, setF] = useState(npt ? { ...NPT_TRONG, ...Object.fromEntries(Object.entries(npt).map(([k, v]) => [k, v ?? ''])),
    giam_tru_tu: thang(npt.giam_tru_tu), giam_tru_den: thang(npt.giam_tru_den) } : NPT_TRONG);
  const [loi, setLoi] = useState('');
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value });
  async function luu(e) {
    e.preventDefault(); setLoi('');
    const body = { ho_ten: f.ho_ten, quan_he: f.quan_he, ngay_sinh: f.ngay_sinh, so_dinh_danh: f.so_dinh_danh, ghi_chu: f.ghi_chu,
      da_dang_ky: f.da_dang_ky, giam_tru_tu: ngayDau(f.giam_tru_tu), giam_tru_den: ngayDau(f.giam_tru_den) };
    try {
      if (npt) await api.put(`/nhan-vien/${nvId}/nguoi-phu-thuoc/${npt.id}`, body); else await api.post(`/nhan-vien/${nvId}/nguoi-phu-thuoc`, body);
      xong();
    } catch (err) { setLoi(loiCua(err)); }
  }
  return (
    <HopThoai tieuDe={npt ? 'Sửa người phụ thuộc' : 'Thêm người phụ thuộc'} rong="max-w-xl" dong={dong}
      moTa="Mỗi người chỉ được tính giảm trừ cho một người nộp thuế trong cùng thời gian."
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button><button form="f-npt" className="nut nut-chinh">Lưu</button></>}>
      <form id="f-npt" onSubmit={luu} className="grid gap-4 sm:grid-cols-2">
        <label className="block sm:col-span-2"><span className="nhan-truong">Họ và tên *</span>
          <input autoFocus required value={f.ho_ten} onChange={doi('ho_ten')} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Quan hệ *</span>
          <select value={f.quan_he} onChange={doi('quan_he')} className="o-nhap">{Object.entries(QUAN_HE).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Ngày sinh</span>
          <ONgay value={f.ngay_sinh} onChange={doi('ngay_sinh')} className="o-nhap" /></label>
        <label className="block sm:col-span-2"><span className="nhan-truong">Số CCCD / mã số thuế người phụ thuộc</span>
          <input inputMode="numeric" value={f.so_dinh_danh} onChange={doi('so_dinh_danh')} placeholder="12 số CCCD — từ 1/7/2025 cũng là MST" className="o-nhap so" /></label>
        <label className="block"><span className="nhan-truong">Giảm trừ từ tháng *</span>
          <ONgay thang required value={f.giam_tru_tu} onChange={doi('giam_tru_tu')} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Đến tháng (bỏ trống = đang giảm trừ)</span>
          <ONgay thang value={f.giam_tru_den} onChange={doi('giam_tru_den')} className="o-nhap" /></label>
        <label className="flex items-center gap-2 text-[13px] sm:col-span-2">
          <input type="checkbox" checked={f.da_dang_ky} onChange={doi('da_dang_ky')} className="size-4" />Đã nộp đăng ký người phụ thuộc cho cơ quan thuế</label>
        <label className="block sm:col-span-2"><span className="nhan-truong">Ghi chú</span>
          <input value={f.ghi_chu} onChange={doi('ghi_chu')} placeholder="Ví dụ: con đang học đại học, cha mẹ hết tuổi lao động" className="o-nhap" /></label>
        <div className="sm:col-span-2"><BaoLoi>{loi}</BaoLoi></div>
      </form>
    </HopThoai>
  );
}

/** Thuế TNCN & người phụ thuộc — mặc định che; mỗi lần "Xem" được ghi nhật ký. */
export default function TheThue({ nv, suaDuoc }) {
  const [du, setDu] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [suaHs, setSuaHs] = useState(null);
  const [hop, setHop] = useState(null); // { npt } | { npt: null }
  async function xem() {
    setDang(true); setLoi('');
    try { setDu((await api.get(`/nhan-vien/${nv.id}/thue`)).data); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  async function luuHs(e) {
    e.preventDefault(); setLoi('');
    try { await api.put(`/nhan-vien/${nv.id}/rieng-tu`, { ...suaHs, nam_uy_quyen_qtt: suaHs.nam_uy_quyen_qtt ? Number(suaHs.nam_uy_quyen_qtt) : null });
      setSuaHs(null); xem(); } catch (err) { setLoi(loiCua(err)); }
  }
  async function xoa(n) {
    if (!window.confirm(`Xoá "${n.ho_ten}"? Nếu chỉ thôi giảm trừ, hãy sửa "Đến tháng" thay vì xoá.`)) return;
    try { await api.delete(`/nhan-vien/${nv.id}/nguoi-phu-thuoc/${n.id}`); xem(); } catch (err) { setLoi(loiCua(err)); }
  }
  const dangTinh = (n) => { const t = new Date().toISOString().slice(0, 7); return thang(n.giam_tru_tu) <= t && (!n.giam_tru_den || thang(n.giam_tru_den) >= t); };

  return (
    <section className="the p-6">
      <TieuDeThe id="thue" icon={Receipt} phu="Mã số thuế, người phụ thuộc giảm trừ gia cảnh, vùng lương tối thiểu — mỗi lần xem đều ghi nhật ký"
        phai={<span className="rounded border border-[#fde68a] bg-[#fffbeb] px-2 py-0.5 text-[11px] font-semibold text-[#92400e]">Bảo mật</span>}>
        Thuế TNCN, Người phụ thuộc & Bảo hiểm
      </TieuDeThe>
      <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>
      {!du ? (
        <button onClick={xem} disabled={dang} className="nut nut-phu">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Eye className="size-4" aria-hidden />} Xem thông tin thuế</button>
      ) : <>
        {(du.luong_duoi_toi_thieu || du.bhxh_duoi_toi_thieu || (du.nguoi_phu_thuoc.length > 0 && !du.ma_so_thue) || du.vung == null) && (
          <ul className="mb-4 space-y-1.5 rounded-lg border border-[#fde68a] bg-[#fffbeb] p-3 text-[13px] text-[#92400e]">
            {du.vung == null && <li className="flex gap-2"><AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />Chưa gán vùng lương tối thiểu cho khu vực / công ty — vào <b>Thuế, BH & Lương vùng</b> để gán.</li>}
            {du.luong_duoi_toi_thieu && <li className="flex gap-2"><AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />Lương thoả thuận thấp hơn lương tối thiểu {VUNG[du.vung]} ({tienVN(du.luong_toi_thieu)}).</li>}
            {du.bhxh_duoi_toi_thieu && <li className="flex gap-2"><AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />Mức đóng BHXH thấp hơn lương tối thiểu {VUNG[du.vung]} ({tienVN(du.luong_toi_thieu)}).</li>}
            {du.nguoi_phu_thuoc.length > 0 && !du.ma_so_thue && <li className="flex gap-2"><AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />Có người phụ thuộc nhưng chưa có mã số thuế của người nộp thuế.</li>}
          </ul>
        )}

        {suaHs ? (
          <form onSubmit={luuHs} className="mb-5 grid gap-4 sm:grid-cols-2">
            <label className="block"><span className="nhan-truong">Mã số thuế cá nhân</span>
              <input value={suaHs.ma_so_thue} onChange={(e) => setSuaHs({ ...suaHs, ma_so_thue: e.target.value })} placeholder="Từ 1/7/2025 = số CCCD" className="o-nhap so" /></label>
            <label className="block"><span className="nhan-truong">Cách tính thuế</span>
              <select value={suaHs.cach_tinh_thue} onChange={(e) => setSuaHs({ ...suaHs, cach_tinh_thue: e.target.value })} className="o-nhap">
                {Object.entries(CACH_TINH).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Đã uỷ quyền quyết toán năm</span>
              <input type="number" min="2000" max="2100" value={suaHs.nam_uy_quyen_qtt} onChange={(e) => setSuaHs({ ...suaHs, nam_uy_quyen_qtt: e.target.value })} placeholder={String(new Date().getFullYear() - 1)} className="o-nhap so" /></label>
            <label className="flex items-center gap-2 self-end pb-2 text-[13px]">
              <input type="checkbox" checked={suaHs.cam_ket_08} onChange={(e) => setSuaHs({ ...suaHs, cam_ket_08: e.target.checked })} className="size-4" />Có cam kết 08/CK-TNCN (không khấu trừ 10%)</label>
            <label className="flex items-center gap-2 text-[13px]">
              <input type="checkbox" checked={suaHs.doan_vien_cong_doan} onChange={(e) => setSuaHs({ ...suaHs, doan_vien_cong_doan: e.target.checked })} className="size-4" />Đoàn viên công đoàn (trừ đoàn phí)</label>
            <label className="flex items-center gap-2 text-[13px]">
              <input type="checkbox" checked={suaHs.lao_dong_nuoc_ngoai} onChange={(e) => setSuaHs({ ...suaHs, lao_dong_nuoc_ngoai: e.target.checked })} className="size-4" />Lao động nước ngoài (không đóng BHTN)</label>
            <div className="flex justify-end gap-2 sm:col-span-2"><button type="button" onClick={() => setSuaHs(null)} className="nut nut-phu">Huỷ</button><button className="nut nut-chinh">Lưu hồ sơ thuế</button></div>
          </form>
        ) : (
          <div className="mb-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <O nhan="Mã số thuế cá nhân">{du.ma_so_thue}</O>
            <O nhan="Cách tính thuế">{CACH_TINH[du.cach_tinh_thue]}</O>
            <O nhan="Vùng lương tối thiểu">{du.vung && `${VUNG[du.vung]} · ${tienVN(du.luong_toi_thieu)}`}</O>
            <O nhan="Uỷ quyền quyết toán">{du.nam_uy_quyen_qtt && `Năm ${du.nam_uy_quyen_qtt}`}</O>
            <O nhan="Cam kết 08/CK-TNCN">{du.cam_ket_08 ? 'Có' : 'Không'}</O>
            <O nhan="Người phụ thuộc tháng này">{`${du.so_npt_thang_nay} người`}</O>
            <O nhan="Đoàn viên công đoàn">{du.doan_vien_cong_doan ? 'Có — trừ đoàn phí' : 'Không'}</O>
            <O nhan="Lao động nước ngoài">{du.lao_dong_nuoc_ngoai ? 'Có — không đóng BHTN' : 'Không'}</O>
          </div>
        )}
        {suaDuoc && !suaHs && <button onClick={() => setSuaHs({ ma_so_thue: du.ma_so_thue || '', cach_tinh_thue: du.cach_tinh_thue, nam_uy_quyen_qtt: du.nam_uy_quyen_qtt || '', cam_ket_08: du.cam_ket_08,
          doan_vien_cong_doan: du.doan_vien_cong_doan, lao_dong_nuoc_ngoai: du.lao_dong_nuoc_ngoai })}
          className="nut nut-phu mb-5"><Pencil className="size-4" aria-hidden />Cập nhật hồ sơ thuế</button>}

        <div className="mb-2 flex items-center justify-between gap-3">
          <h3 className="font-semibold">Người phụ thuộc ({du.nguoi_phu_thuoc.length})</h3>
          {suaDuoc && <button onClick={() => setHop({ npt: null })} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm</button>}
        </div>
        {!du.nguoi_phu_thuoc.length ? <p className="mb-5 text-[13px] text-slate-500">Chưa đăng ký người phụ thuộc nào.</p> : (
          <div className="mb-5 overflow-x-auto rounded-lg border border-slate-200">
            <table className="w-full min-w-[640px] text-[13px]">
              <thead className="bg-slate-50 text-left text-[11px] uppercase tracking-wide text-slate-500">
                <tr><th className="px-3 py-2">Họ tên</th><th className="px-3 py-2">Quan hệ</th><th className="px-3 py-2">Số định danh</th><th className="px-3 py-2">Giảm trừ</th><th className="px-3 py-2">Đăng ký</th>{suaDuoc && <th className="w-20" />}</tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {du.nguoi_phu_thuoc.map((n) => (
                  <tr key={n.id} className={dangTinh(n) ? '' : 'text-slate-400'}>
                    <td className="px-3 py-2"><div className="font-medium">{n.ho_ten}</div>{n.ngay_sinh && <div className="text-[11.5px] text-slate-500">{ngayVN(n.ngay_sinh)}</div>}</td>
                    <td className="px-3 py-2">{QUAN_HE[n.quan_he]}</td>
                    <td className="so px-3 py-2">{n.so_dinh_danh || '—'}</td>
                    <td className="so px-3 py-2">{thangVN(n.giam_tru_tu)} → {n.giam_tru_den ? thangVN(n.giam_tru_den) : 'nay'}</td>
                    <td className="px-3 py-2">{n.da_dang_ky ? <Nhan mau="xanh">Đã nộp</Nhan> : <Nhan mau="vang">Chưa nộp</Nhan>}</td>
                    {suaDuoc && <td className="px-2 py-2 text-right">
                      <button onClick={() => setHop({ npt: n })} className="rounded p-1.5 pointer-coarse:p-3 text-slate-400 hover:bg-slate-100 hover:text-navy-900" aria-label={`Sửa ${n.ho_ten}`}><Pencil className="size-4" /></button>
                      <button onClick={() => xoa(n)} className="rounded p-1.5 pointer-coarse:p-3 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá ${n.ho_ten}`}><Trash2 className="size-4" /></button></td>}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        <TinhThuThue key={`${du.so_npt_thang_nay}-${du.cach_tinh_thue}`} soNpt={du.so_npt_thang_nay} cach={du.cach_tinh_thue} />
      </>}
      {hop && <SuaNpt nvId={nv.id} npt={hop.npt} dong={() => setHop(null)} xong={() => { setHop(null); xem(); }} />}
    </section>
  );
}
