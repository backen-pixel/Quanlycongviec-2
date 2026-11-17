import { useState } from 'react';
import clsx from 'clsx';
import { Eye, FileText, IdCard, Loader2, Pencil, Siren } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ngayVN, tienVN } from '../../lib/dinhDang';
import { BaoLoi } from '../HuyHieu';
import ONgay from '../ONgay';

export function O({ nhan, children, rong, nhanh }) {
  return (
    <div className={clsx('rounded bg-slate-50 px-3 py-2.5', rong && 'sm:col-span-2')}>
      <div className="nhan-nho !text-[10px]">{nhan}</div>
      <div className="so mt-0.5 flex items-center justify-between gap-2 font-medium">{children || <span className="text-slate-400">Chưa có</span>}{nhanh}</div>
    </div>
  );
}

export function TieuDeThe({ icon: Icon, children, phu, phai, id }) {
  return (
    <div id={id} className="mb-5 flex scroll-mt-24 items-start gap-3">
      <span className="flex size-10 shrink-0 items-center justify-center rounded bg-accent-50 text-accent-700"><Icon className="size-5" aria-hidden /></span>
      <div className="min-w-0 flex-1"><h2 className="text-lg font-semibold">{children}</h2>{phu && <p className="text-xs text-slate-500">{phu}</p>}</div>
      {phai}
    </div>
  );
}

const GIOI_TINH = { nam: 'Nam', nu: 'Nữ', khac: 'Khác' };
const LOAI_HD = { thu_viec: 'Thử việc', xac_dinh_thoi_han: 'Xác định thời hạn', khong_xac_dinh_thoi_han: 'Không xác định thời hạn', thoi_vu: 'Thời vụ' };

/** 1. Thông tin nhân sự & liên hệ (bảng nhan_vien — đồng nghiệp xem được). */
export function TheThongTin({ nv, suaDuoc, xong }) {
  const [sua, setSua] = useState(false);
  const [f, setF] = useState(null);
  const [loi, setLoi] = useState('');
  const batDau = () => { setF({ ho_ten: nv.ho_ten, email: nv.email || '', so_dien_thoai: nv.so_dien_thoai || '', email_ca_nhan: nv.email_ca_nhan || '',
    ngay_sinh: nv.ngay_sinh || '', gioi_tinh: nv.gioi_tinh || '', quoc_tich: nv.quoc_tich || '', dan_toc: nv.dan_toc || '', ngay_vao: nv.ngay_vao,
    phep_nam_co_ban: nv.phep_nam_co_ban }); setSua(true); };
  async function luu(e) {
    e.preventDefault(); setLoi('');
    try { await api.patch(`/nhan-vien/${nv.id}`, { ...f, phep_nam_co_ban: Number(f.phep_nam_co_ban) }); setSua(false); xong(); } catch (err) { setLoi(loiCua(err)); }
  }
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  return (
    <section className="the p-6">
      <TieuDeThe id="thong-tin" icon={IdCard} phu="Dữ liệu định danh và kênh liên lạc"
        phai={suaDuoc && !sua && <button onClick={batDau} className="flex items-center gap-1 text-[13px] font-semibold text-accent-600"><Pencil className="size-3.5" aria-hidden />Sửa</button>}>
        Thông tin nhân sự & Liên hệ thường trực
      </TieuDeThe>
      {sua ? (
        <form onSubmit={luu} className="grid gap-4 sm:grid-cols-2">
          <div className="sm:col-span-2"><BaoLoi>{loi}</BaoLoi></div>
          {[['ho_ten', 'Họ và tên', 'text'], ['email', 'Email công vụ (đăng nhập)', 'email'], ['so_dien_thoai', 'Số điện thoại', 'text'],
            ['email_ca_nhan', 'Email cá nhân dự phòng', 'email'], ['ngay_sinh', 'Ngày sinh', 'date'], ['ngay_vao', 'Ngày vào', 'date'],
            ['quoc_tich', 'Quốc tịch', 'text'], ['dan_toc', 'Dân tộc', 'text']].map(([k, nhan, kieu]) => (
            <label key={k} className="block"><span className="nhan-truong">{nhan}</span>
              {kieu === 'date'
                ? <ONgay value={f[k]} onChange={doi(k)} required={k === 'ngay_vao'} className="o-nhap" />
                : <input type={kieu} value={f[k]} onChange={doi(k)} required={k === 'ho_ten' || k === 'ngay_vao'} className="o-nhap" />}</label>
          ))}
          <label className="block"><span className="nhan-truong">Giới tính</span>
            <select value={f.gioi_tinh} onChange={doi('gioi_tinh')} className="o-nhap"><option value="">—</option>{Object.entries(GIOI_TINH).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Phép năm cơ bản (Điều 113)</span>
            <select value={f.phep_nam_co_ban} onChange={doi('phep_nam_co_ban')} className="o-nhap">
              <option value={12}>12 ngày — điều kiện bình thường</option><option value={14}>14 ngày — chưa thành niên, khuyết tật, nặng nhọc độc hại</option>
              <option value={16}>16 ngày — đặc biệt nặng nhọc độc hại</option></select></label>
          <div className="flex items-end justify-end gap-2 sm:col-span-2">
            <button type="button" onClick={() => setSua(false)} className="nut nut-phu">Huỷ</button><button className="nut nut-chinh">Lưu thay đổi</button>
          </div>
        </form>
      ) : (
        <div className="grid gap-3 sm:grid-cols-2">
          <O nhan="Email công vụ (chính thức)">{nv.email}</O>
          <O nhan="Email cá nhân dự phòng">{nv.email_ca_nhan}</O>
          <O nhan="Số điện thoại cá nhân">{nv.so_dien_thoai}</O>
          <O nhan="Ngày sinh & giới tính">{[nv.ngay_sinh && ngayVN(nv.ngay_sinh), GIOI_TINH[nv.gioi_tinh]].filter(Boolean).join(' • ')}</O>
          <O nhan="Quốc tịch & dân tộc">{[nv.quoc_tich, nv.dan_toc].filter(Boolean).join(' • ')}</O>
          <O nhan="Ngày vào · Ngày nghỉ">{ngayVN(nv.ngay_vao)}{nv.ngay_nghi ? ` → ${ngayVN(nv.ngay_nghi)}` : ''}</O>
          <O nhan="Phép năm cơ bản">{`${nv.phep_nam_co_ban} ngày + 1 ngày mỗi đủ 5 năm`}</O>
        </div>
      )}
    </section>
  );
}

const TRUONG_RT = [
  ['cccd', 'Số CCCD / mã định danh', 'text'], ['ngay_cap_cccd', 'Ngày cấp CCCD', 'date'], ['noi_cap_cccd', 'Nơi cấp', 'text'],
  ['dia_chi', 'Địa chỉ thường trú & nơi ở', 'text'], ['lien_he_khan_cap', 'Người liên hệ khẩn cấp', 'text'],
  ['loai_hop_dong', 'Loại hợp đồng', 'chon'], ['so_hop_dong', 'Số hợp đồng', 'text'], ['ngay_ky_hop_dong', 'Ngày ký', 'date'], ['ngay_het_han_hop_dong', 'Ngày hết hạn', 'date'],
  ['luong', 'Lương thoả thuận (VNĐ/tháng)', 'number'], ['muc_dong_bhxh', 'Mức đóng BHXH & Y tế', 'number'], ['so_so_bhxh', 'Số sổ BHXH', 'text'],
  ['ngan_hang', 'Ngân hàng nhận lương', 'text'], ['so_tai_khoan', 'Số tài khoản', 'text'],
];

/** 2. Hợp đồng, lương & thông tin riêng — mặc định che; mỗi lần "Xem" được ghi nhật ký. */
export function TheHopDong({ nv, xemDuoc, suaDuoc }) {
  const [du, setDu] = useState(null);
  const [sua, setSua] = useState(false);
  const [f, setF] = useState({});
  const [loi, setLoi] = useState('');
  const [dangTai, setDangTai] = useState(false);
  async function xem() {
    setDangTai(true); setLoi('');
    try { const { data } = await api.get(`/nhan-vien/${nv.id}/rieng-tu`); setDu(data); return data; } catch (e) { setLoi(loiCua(e)); return null; } finally { setDangTai(false); }
  }
  async function batDauSua() { const d = du || await xem(); if (d) { setF(Object.fromEntries(TRUONG_RT.map(([k]) => [k, d[k] ?? '']))); setSua(true); } }
  async function luu(e) {
    e.preventDefault(); setLoi('');
    try { await api.put(`/nhan-vien/${nv.id}/rieng-tu`, f); setSua(false); await xem(); } catch (err) { setLoi(loiCua(err)); }
  }
  const hien = (k) => {
    if (!du) return <span className="tracking-[0.2em] text-slate-300" aria-label="Đã ẩn">••••••</span>;
    const v = du[k];
    if (v == null || v === '') return null;
    if (k === 'luong' || k === 'muc_dong_bhxh') return tienVN(v);
    if (k === 'loai_hop_dong') return LOAI_HD[v];
    if (k.startsWith('ngay')) return ngayVN(v);
    return String(v);
  };
  return (
    <section className="the p-6">
      <TieuDeThe id="hop-dong" icon={FileText} phu="Thông tin bảo mật — chỉ nhân sự có thẩm quyền xem; mỗi lần xem đều ghi nhật ký"
        phai={<span className="rounded border border-[#fde68a] bg-[#fffbeb] px-2 py-0.5 text-[11px] font-semibold text-[#92400e]">Bảo mật</span>}>
        Hợp đồng lao động, Lương & Bảo hiểm
      </TieuDeThe>
      <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>
      {sua ? (
        <form onSubmit={luu} className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {TRUONG_RT.map(([k, nhan, kieu]) => (
            <label key={k} className={clsx('block', k === 'dia_chi' && 'sm:col-span-2')}><span className="nhan-truong">{nhan}</span>
              {kieu === 'chon' ? (
                <select value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} className="o-nhap"><option value="">—</option>{Object.entries(LOAI_HD).map(([a, b]) => <option key={a} value={a}>{b}</option>)}</select>
              ) : kieu === 'date' ? <ONgay value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} className="o-nhap" />
                : <input type={kieu} min={kieu === 'number' ? 0 : undefined} value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} className="o-nhap" />}
            </label>
          ))}
          <div className="flex justify-end gap-2 sm:col-span-2 lg:col-span-3"><button type="button" onClick={() => setSua(false)} className="nut nut-phu">Huỷ</button><button className="nut nut-chinh">Lưu thông tin riêng</button></div>
        </form>
      ) : (
        <>
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {TRUONG_RT.map(([k, nhan]) => <O key={k} nhan={nhan} rong={k === 'dia_chi'}>{hien(k)}</O>)}
          </div>
          <div className="mt-4 flex flex-wrap items-center gap-3">
            {!du && xemDuoc && <button onClick={xem} disabled={dangTai} className="nut nut-nhan">{dangTai ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Eye className="size-4" aria-hidden />} Xem thông tin nhạy cảm</button>}
            {suaDuoc && <button onClick={batDauSua} className="nut nut-phu"><Pencil className="size-4" aria-hidden /> Cập nhật</button>}
            <span className="flex items-center gap-1.5 text-xs text-slate-500"><Siren className="size-3.5 text-[#92400e]" aria-hidden />Lần xem này được ghi nhật ký kiểm toán</span>
          </div>
        </>
      )}
    </section>
  );
}
