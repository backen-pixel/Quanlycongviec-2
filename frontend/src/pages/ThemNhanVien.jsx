import { useEffect, useMemo, useState } from 'react';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import {
  ArrowLeft, ArrowRight, Briefcase, Check, CheckCircle2, FileText, IdCard, KeyRound, Laptop, Lightbulb, Loader2,
  RefreshCw, Save, ShieldCheck, Wallet, X,
} from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay, danhMucCua } from '../lib/useCay';
import { chuCaiDau, gioCuaLuc, homNay, ngayVN, tienVN } from '../lib/dinhDang';
import { BaoLoi, ChuCai, DauTrang } from '../components/HuyHieu';
import { MatKhauTam } from '../components/hoSo/HopThoaiHoSo';
import MaTranQuyen, { gonQuyenRieng, useDanhMucQuyen } from '../components/nhanVien/MaTranQuyen';
import ONgay from '../components/ONgay';

const BUOC = [['Thông tin cá nhân', 'CCCD, địa chỉ thường trú, liên hệ', IdCard], ['Hợp đồng & Chế độ', 'Vị trí, hợp đồng, lương, BHXH', Briefcase],
  ['Tài khoản & Phân quyền', 'Email công vụ, vai trò, đăng nhập', ShieldCheck], ['Cấp phát tài sản & Xác nhận', 'Thiết bị, rà soát lần cuối', Laptop]];
const LOAI_HD = { thu_viec: 'Hợp đồng thử việc', xac_dinh_thoi_han: 'Xác định thời hạn (12–36 tháng)', khong_xac_dinh_thoi_han: 'Không xác định thời hạn', thoi_vu: 'Thời vụ' };
// shortcut: tỷ lệ BH doanh nghiệp đóng (BHXH 17,5% + BHYT 3% + BHTN 1%) chỉ để ƯỚC TÍNH trên màn; đổi khi luật đổi
const TY_LE_BH_DN = 0.215;
const NHAP = 'qlcv2-nhap-nhan-vien';
// nội dung cuộn trong khung <main>, không phải window → cuộn tới đầu trang bằng phần tử
const lenDau = () => document.getElementById('dau-wizard')?.scrollIntoView({ behavior: 'smooth', block: 'start' });
const soHdMoi = () => `HĐLĐ-${new Date().getFullYear()}-${String(Math.floor(Math.random() * 9000) + 1000)}`;
const TRONG = { ho_ten: '', gioi_tinh: '', ngay_sinh: '', quoc_tich: 'Việt Nam', dan_toc: '', email_ca_nhan: '', so_dien_thoai: '',
  cccd: '', ngay_cap_cccd: '', noi_cap_cccd: '', dia_chi: '', lien_he_khan_cap: '',
  ngay_vao: homNay(), phong_ban_id: '', chuc_danh_id: '', khu_vuc_id: '', quan_ly_id: '',
  loai_hop_dong: 'thu_viec', so_hop_dong: soHdMoi(), ngay_ky_hop_dong: homNay(), ngay_het_han_hop_dong: '',
  luong: '', muc_dong_bhxh: '', ma_so_thue: '', ngan_hang: '', so_tai_khoan: '',
  email: '', vai_tro: 'nhan_vien', cap_tai_khoan: false, quyen_rieng: {}, cong_ty_id: '' };

function Truong({ nhan, batBuoc, rong, children, phai }) {
  return (
    <label className={clsx('block', rong && 'sm:col-span-2')}>
      <span className="mb-1 flex items-center justify-between"><span className="nhan-truong !mb-0">{nhan}{batBuoc && <span className="text-red-600"> *</span>}</span>{phai}</span>
      {children}
    </label>
  );
}

function Khoi({ icon: Icon, tieuDe, moTa, children, phai }) {
  return (
    <section className="the p-6">
      <div className="mb-5 flex flex-wrap items-start justify-between gap-3">
        <div className="flex items-start gap-3">
          <span className="flex size-10 shrink-0 items-center justify-center rounded bg-accent-50 text-accent-700"><Icon className="size-5" aria-hidden /></span>
          <div><h2 className="text-base font-semibold">{tieuDe}</h2><p className="text-[13px] text-slate-500">{moTa}</p></div>
        </div>{phai}
      </div>
      <div className="grid gap-4 sm:grid-cols-2">{children}</div>
    </section>
  );
}

export default function ThemNhanVien() {
  const { toi, congTy, coQuyen, dsVaiTro, laQuanTriHst } = useAuth();
  const dmQuyen = useDanhMucQuyen(congTy?.he_sinh_thai_id);
  const { cay } = useCay();
  const dieuHuong = useNavigate();
  const [f, setF] = useState(() => { try { return { ...TRONG, ...JSON.parse(localStorage.getItem(NHAP) || '{}') }; } catch { return TRONG; } });
  // công ty nhận người: chỉ công ty cùng HST mà tôi có quyền "Thêm nhân viên"; mặc định công ty đang chọn
  const dsCongTy = (toi?.cong_ty || []).filter((c) => c.he_sinh_thai_id === congTy?.he_sinh_thai_id && coQuyen('nhan_vien.them', c.id));
  const ctId = dsCongTy.some((c) => c.id === f.cong_ty_id) ? f.cong_ty_id : congTy?.id;
  const dm = useMemo(() => danhMucCua(cay, ctId), [cay, ctId]);
  const [buoc, setBuoc] = useState(0);
  const [dsQl, setDsQl] = useState([]);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const [luuNhapLuc, setLuuNhapLuc] = useState(null);
  const [mk, setMk] = useState(null);

  useEffect(() => {
    if (ctId) api.get('/nhan-vien', { params: { cong_ty_id: ctId, so_dong: 100 } }).then((r) => setDsQl(r.data.du_lieu)).catch(() => {});
  }, [ctId]);
  // tự lưu nháp mỗi khi đổi (không lưu cờ cấp tài khoản)
  useEffect(() => {
    const t = setTimeout(() => { try { localStorage.setItem(NHAP, JSON.stringify(f)); setLuuNhapLuc(new Date()); } catch { /* bỏ qua */ } }, 800);
    return () => clearTimeout(t);
  }, [f]);

  if (congTy && !coQuyen('nhan_vien.them')) return <Navigate to="/nhan-vien" replace />;
  if (!congTy) return null;

  const rt = coQuyen('nhan_vien.xem_rieng_tu', ctId); // được nhập lương / CCCD / ngân hàng ở công ty nhận người
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value,
    ...(k === 'phong_ban_id' && !e.target.value && { khu_vuc_id: '' }) }); // bỏ phòng ban → bỏ luôn khu vực (chọn theo thứ tự)
  // đổi công ty → bỏ phòng ban / khu vực / chức danh / quản lý của công ty cũ
  const doiCongTy = (e) => setF({ ...f, cong_ty_id: e.target.value, phong_ban_id: '', khu_vuc_id: '', chuc_danh_id: '', quan_ly_id: '' });
  const ten = (ds, id, c = 'ten') => ds.find((x) => x.id === id)?.[c];
  const chon = (k, ds, c = 'ten', khoa = false, goiY = '— Chưa chọn —') => (
    <select value={f[k]} onChange={doi(k)} disabled={khoa} className="o-nhap disabled:bg-slate-50 disabled:text-slate-400">
      <option value="">{goiY}</option>{ds.map((x) => <option key={x.id} value={x.id}>{x[c]}</option>)}</select>
  );
  const dien = [f.ho_ten, f.ngay_vao, f.chuc_danh_id, f.phong_ban_id, f.email, rt ? f.luong : 1, rt ? f.cccd : 1].filter(Boolean).length;
  const tienDo = Math.round((dien / 7) * 100);
  const loiBuoc = () => (buoc === 0 && !f.ho_ten.trim() ? 'Vui lòng nhập họ và tên nhân viên' : buoc === 1 && !f.ngay_vao ? 'Cần ngày bắt đầu làm việc' : '');

  function tiep() { const l = loiBuoc(); setLoi(l); if (!l) { setBuoc(buoc + 1); lenDau(); } }
  async function luu() {
    setLoi(''); setDangGui(true);
    const rieng = rt ? Object.fromEntries(['cccd', 'ngay_cap_cccd', 'noi_cap_cccd', 'dia_chi', 'lien_he_khan_cap', 'loai_hop_dong', 'so_hop_dong',
      'ngay_ky_hop_dong', 'ngay_het_han_hop_dong', 'luong', 'muc_dong_bhxh', 'ma_so_thue', 'ngan_hang', 'so_tai_khoan'].map((k) => [k, f[k]])) : undefined;
    try {
      const { data } = await api.post('/nhan-vien', {
        cong_ty_id: ctId, ho_ten: f.ho_ten, email: f.email, so_dien_thoai: f.so_dien_thoai, ngay_vao: f.ngay_vao,
        phong_ban_id: f.phong_ban_id, chuc_danh_id: f.chuc_danh_id, khu_vuc_id: f.khu_vuc_id, quan_ly_id: f.quan_ly_id, vai_tro: f.vai_tro,
        ho_so: { gioi_tinh: f.gioi_tinh, ngay_sinh: f.ngay_sinh, quoc_tich: f.quoc_tich, dan_toc: f.dan_toc, email_ca_nhan: f.email_ca_nhan },
        rieng_tu: rieng,
      });
      localStorage.removeItem(NHAP);
      // quyền riêng lưu sau khi có hồ sơ (chỉ quản lý HST; DB kiểm lại)
      const quyenRieng = gonQuyenRieng(f.quyen_rieng, dmQuyen.gocCua(f.vai_tro));
      if (laQuanTriHst() && f.vai_tro !== 'quan_tri' && Object.keys(quyenRieng).length) {
        try { await api.put(`/nhan-vien/${data.id}/quyen-rieng`, { cong_ty_id: ctId, quyen: quyenRieng }); } catch (e) { alert(`Đã lưu hồ sơ nhưng chưa lưu được quyền riêng: ${loiCua(e)}`); }
      }
      if (f.cap_tai_khoan && f.email) {
        try { const r = await api.post(`/nhan-vien/${data.id}/tai-khoan`); setMk({ ...r.data, id: data.id }); setDangGui(false); return; } catch (e) { alert(`Đã lưu hồ sơ nhưng chưa cấp được tài khoản: ${loiCua(e)}`); }
      }
      dieuHuong(`/nhan-vien/${data.id}`);
    } catch (e) { setLoi(loiCua(e)); setDangGui(false); lenDau(); }
  }

  return (
    <div id="dau-wizard" className="scroll-mt-4 p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Quản trị nhân lực', 'Danh mục nhân sự', 'Thêm mới nhân sự (Wizard)']} tieuDe="Tiếp nhận & Tạo mới Hồ sơ Nhân sự"
        phu={<span className="rounded bg-accent-50 px-2.5 py-1 text-[11px] font-bold uppercase tracking-wider text-navy-800">Standard onboarding flow</span>}
        moTa="Thiết lập hồ sơ 360°, thông tin hợp đồng pháp lý, tài khoản hệ thống và vai trò ban đầu cho nhân viên mới.">
        <button onClick={() => { localStorage.removeItem(NHAP); dieuHuong('/nhan-vien'); }} className="nut !h-9 text-slate-600 hover:bg-slate-100"><X className="size-4" aria-hidden /> Huỷ bỏ</button>
        <button onClick={() => { localStorage.setItem(NHAP, JSON.stringify(f)); setLuuNhapLuc(new Date()); }} className="nut nut-phu"><Save className="size-4" aria-hidden /> Lưu bản nháp</button>
      </DauTrang>

      <div className="the mb-6 p-5">
        <ol className="grid gap-4 md:grid-cols-4">
          {BUOC.map(([t, p, Icon], i) => (
            <li key={t}><button type="button" onClick={() => i < buoc && setBuoc(i)} disabled={i > buoc} className="flex w-full items-center gap-3 text-left">
              <span className={clsx('flex size-11 shrink-0 items-center justify-center rounded', i < buoc ? 'bg-[#ecfdf5] text-[#065f46]' : i === buoc ? 'bg-accent-600 text-white' : 'bg-slate-100 text-slate-400')}>
                {i < buoc ? <CheckCircle2 className="size-5" aria-hidden /> : <Icon className="size-5" aria-hidden />}</span>
              <span className="min-w-0"><span className={clsx('block text-[11px] font-bold uppercase', i === buoc ? 'text-accent-600' : 'text-slate-500')}>Bước {i + 1} · {i < buoc ? 'Hoàn tất' : i === buoc ? 'Đang điền' : 'Kế tiếp'}</span>
                <span className={clsx('block truncate font-semibold', i > buoc && 'text-slate-400')}>{t}</span><span className="block truncate text-xs text-slate-500">{p}</span></span>
            </button></li>
          ))}
        </ol>
        <div className="mt-4 h-1.5 rounded-full bg-slate-100"><div className="h-1.5 rounded-full bg-accent-600 transition-all" style={{ width: `${((buoc + 1) / 4) * 100}%` }} /></div>
      </div>

      <div className="grid gap-6 xl:grid-cols-[1fr_360px]">
        <div className="min-w-0 space-y-6">
          <BaoLoi>{loi}</BaoLoi>
          {buoc === 0 && <>
            <Khoi icon={IdCard} tieuDe="Thông tin định danh cá nhân" moTa="Mã nhân viên tự sinh khi lưu.">
              <Truong nhan="Họ và tên" batBuoc rong><input autoFocus value={f.ho_ten} onChange={doi('ho_ten')} placeholder="Ví dụ: Nguyễn Văn An" className="o-nhap" /></Truong>
              <Truong nhan="Giới tính"><select value={f.gioi_tinh} onChange={doi('gioi_tinh')} className="o-nhap"><option value="">—</option><option value="nam">Nam</option><option value="nu">Nữ</option><option value="khac">Khác</option></select></Truong>
              <Truong nhan="Ngày sinh"><ONgay value={f.ngay_sinh} onChange={doi('ngay_sinh')} className="o-nhap" /></Truong>
              <Truong nhan="Quốc tịch"><input value={f.quoc_tich} onChange={doi('quoc_tich')} className="o-nhap" /></Truong>
              <Truong nhan="Dân tộc"><input value={f.dan_toc} onChange={doi('dan_toc')} className="o-nhap" /></Truong>
              <Truong nhan="Số điện thoại cá nhân"><input value={f.so_dien_thoai} onChange={doi('so_dien_thoai')} className="o-nhap" /></Truong>
              <Truong nhan="Email cá nhân dự phòng"><input type="email" value={f.email_ca_nhan} onChange={doi('email_ca_nhan')} className="o-nhap" /></Truong>
            </Khoi>
            {rt ? (
              <Khoi icon={FileText} tieuDe="Giấy tờ & liên hệ (bảo mật)" moTa="Lưu ở vùng riêng tư — chỉ người có quyền xem, mỗi lần xem ghi nhật ký.">
                <Truong nhan="Số CCCD / mã định danh"><input value={f.cccd} onChange={doi('cccd')} className="o-nhap" /></Truong>
                <Truong nhan="Ngày cấp"><ONgay value={f.ngay_cap_cccd} onChange={doi('ngay_cap_cccd')} className="o-nhap" /></Truong>
                <Truong nhan="Nơi cấp" rong><input value={f.noi_cap_cccd} onChange={doi('noi_cap_cccd')} className="o-nhap" /></Truong>
                <Truong nhan="Địa chỉ thường trú & nơi ở hiện nay" rong><input value={f.dia_chi} onChange={doi('dia_chi')} className="o-nhap" /></Truong>
                <Truong nhan="Người liên hệ khẩn cấp" rong><input value={f.lien_he_khan_cap} onChange={doi('lien_he_khan_cap')} placeholder="Họ tên (quan hệ) – số điện thoại" className="o-nhap" /></Truong>
              </Khoi>
            ) : <p className="rounded bg-slate-100 px-4 py-3 text-[13px] text-slate-600">CCCD, địa chỉ, lương… do người có quyền "Xem lương & thông tin riêng" nhập sau trong hồ sơ.</p>}
          </>}

          {buoc === 1 && <>
            <Khoi icon={Briefcase} tieuDe="Khối 1: Hợp đồng & Vị trí công tác" moTa="Phân bổ tổ chức, chức vụ quản lý và quan hệ hợp đồng chính thức" phai={<span className="text-xs text-slate-500">Trường bắt buộc (*)</span>}>
              {rt && <Truong nhan="Loại hợp đồng lao động"><select value={f.loai_hop_dong} onChange={doi('loai_hop_dong')} className="o-nhap">{Object.entries(LOAI_HD).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select></Truong>}
              {rt && <Truong nhan="Số hiệu hợp đồng" phai={<button type="button" onClick={() => setF({ ...f, so_hop_dong: soHdMoi() })} className="flex items-center gap-1 text-xs font-semibold text-accent-600"><RefreshCw className="size-3" aria-hidden />Tạo lại</button>}>
                <input value={f.so_hop_dong} onChange={doi('so_hop_dong')} className="o-nhap font-mono" /></Truong>}
              <Truong nhan="Ngày bắt đầu làm việc" batBuoc><ONgay value={f.ngay_vao} onChange={doi('ngay_vao')} className="o-nhap" /></Truong>
              {rt && <Truong nhan="Ngày hết hạn hợp đồng"><ONgay value={f.ngay_het_han_hop_dong} onChange={doi('ngay_het_han_hop_dong')} className="o-nhap" /></Truong>}
              <div className="sm:col-span-2 -mb-1 mt-1 border-t border-slate-100 pt-4 nhan-nho">Vị trí công tác — chọn lần lượt</div>
              <Truong nhan="1. Công ty" batBuoc>
                <select value={ctId || ''} onChange={doiCongTy} disabled={dsCongTy.length < 2} className="o-nhap disabled:bg-slate-50">
                  {dsCongTy.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}
                </select></Truong>
              <Truong nhan="2. Phòng ban">{chon('phong_ban_id', dm.phongBan, 'ten', !ctId, dm.phongBan.length ? '— Chọn phòng ban —' : 'Công ty chưa có phòng ban')}</Truong>
              <Truong nhan="3. Khu vực (địa điểm làm việc chính thức)">
                {chon('khu_vuc_id', dm.khuVuc, 'ten', !f.phong_ban_id, !f.phong_ban_id ? 'Chọn phòng ban trước' : dm.khuVuc.length ? '— Chọn khu vực —' : 'Công ty chưa có khu vực')}</Truong>
              <Truong nhan="4. Chức danh công việc">{chon('chuc_danh_id', dm.chucDanh, 'ten', !ctId)}</Truong>
              <Truong nhan="Quản lý trực tiếp" rong>{chon('quan_ly_id', dsQl, 'ho_ten', !ctId, '— Không có —')}</Truong>
            </Khoi>
            {rt && (
              <Khoi icon={Wallet} tieuDe="Khối 2: Chế độ Lương, Bảo hiểm & Thuế TNCN" moTa="Thông số bảo mật tài chính, tài khoản thanh toán" phai={<span className="rounded bg-slate-100 px-2 py-1 text-xs text-slate-600">Dữ liệu bảo mật</span>}>
                <Truong nhan="Lương thoả thuận thực tế (VNĐ / tháng)"><input type="number" min="0" step="100000" value={f.luong} onChange={doi('luong')} className="o-nhap so text-right text-base font-semibold" /></Truong>
                <div className="rounded bg-accent-50 p-3 text-[13px]"><div className="text-slate-600">Ước tính chi phí doanh nghiệp / tháng</div>
                  <div className="so font-semibold text-accent-700">{f.luong ? `~ ${tienVN(Math.round(Number(f.luong) + Number(f.muc_dong_bhxh || f.luong) * TY_LE_BH_DN))}` : '—'}</div>
                  <div className="text-xs text-slate-500">Gồm 21,5% bảo hiểm bắt buộc phía doanh nghiệp (ước tính)</div></div>
                <Truong nhan="Mức lương cơ bản đóng BHXH"><input type="number" min="0" value={f.muc_dong_bhxh} onChange={doi('muc_dong_bhxh')} className="o-nhap so text-right" /></Truong>
                <Truong nhan="Mã số thuế thu nhập cá nhân (MST)"><input value={f.ma_so_thue} onChange={doi('ma_so_thue')} placeholder="Từ 1/7/2025 = số CCCD" className="o-nhap" />
                  <span className="mt-1 block text-[11.5px] text-slate-500">Người phụ thuộc khai trong hồ sơ sau khi tạo (mục Thuế TNCN).</span></Truong>
                <Truong nhan="Ngân hàng nhận lương"><input value={f.ngan_hang} onChange={doi('ngan_hang')} placeholder="Vietcombank" className="o-nhap" /></Truong>
                <Truong nhan="Số tài khoản ngân hàng"><input value={f.so_tai_khoan} onChange={doi('so_tai_khoan')} className="o-nhap so" /></Truong>
              </Khoi>
            )}
          </>}

          {buoc === 2 && (
            <Khoi icon={ShieldCheck} tieuDe="Tài khoản hệ thống & Vai trò" moTa="Quyết định người này đăng nhập bằng gì và được làm gì trong công ty.">
              <Truong nhan="Email công vụ (dùng để đăng nhập)" rong><input type="email" value={f.email} onChange={doi('email')} placeholder="ten.ho@congty.vn" className="o-nhap" /></Truong>
              <fieldset className="sm:col-span-2"><legend className="nhan-truong">Vai trò hệ thống</legend>
                <div className="grid gap-3 md:grid-cols-3">
                  {dsVaiTro.filter((v) => v.ma !== 'quan_tri' || coQuyen('to_chuc.sua', ctId)).map((v) => (
                    <label key={v.ma} className={clsx('flex cursor-pointer gap-3 rounded border p-4', f.vai_tro === v.ma ? 'border-accent-600 bg-accent-50' : 'border-slate-200 hover:bg-slate-50')}>
                      <input type="radio" name="vai_tro" value={v.ma} checked={f.vai_tro === v.ma} onChange={doi('vai_tro')} className="mt-0.5 size-4 accent-accent-600" />
                      <span><span className="block font-semibold">{v.ten}</span><span className="text-[13px] text-slate-500">{v.mo_ta}</span></span>
                    </label>
                  ))}
                </div></fieldset>
              <div className="sm:col-span-2">
                <MaTranQuyen dm={dmQuyen} vaiTro={f.vai_tro} rieng={f.quyen_rieng} suaDuoc={laQuanTriHst()}
                  onDoi={(q) => setF({ ...f, quyen_rieng: q })} />
              </div>
              {coQuyen('nhan_vien.tai_khoan') && (
                <label className={clsx('flex gap-3 rounded border p-4 sm:col-span-2', f.email ? 'border-slate-200' : 'opacity-50')}>
                  <input type="checkbox" disabled={!f.email} checked={f.cap_tai_khoan} onChange={doi('cap_tai_khoan')} className="mt-0.5 size-4 accent-accent-600" />
                  <span><span className="flex items-center gap-2 font-semibold"><KeyRound className="size-4" aria-hidden />Cấp tài khoản đăng nhập ngay sau khi lưu</span>
                    <span className="text-[13px] text-slate-500">Hệ thống sinh mật khẩu tạm, hiện một lần để bạn chuyển cho nhân viên.{!f.email && ' Cần email công vụ.'}</span></span>
                </label>
              )}
            </Khoi>
          )}

          {buoc === 3 && <>
            <section className="the p-6">
              <h2 className="mb-2 flex items-center gap-2 font-semibold"><Laptop className="size-5 text-accent-600" aria-hidden />Cấp phát tài sản</h2>
              <p className="text-[13px] text-slate-500">Phân hệ tài sản chưa có — bước này bỏ qua. Thiết bị sẽ cấp phát ở đây khi phân hệ được bật.</p>
            </section>
            <section className="the p-6">
              <h2 className="mb-4 flex items-center gap-2 font-semibold"><CheckCircle2 className="size-5 text-[#065f46]" aria-hidden />Rà soát lần cuối</h2>
              <dl className="grid gap-x-8 gap-y-2 text-[13px] sm:grid-cols-2">
                {[['Họ tên', f.ho_ten], ['Ngày vào', ngayVN(f.ngay_vao)], ['Công ty', ten(dsCongTy, ctId)], ['Phòng ban', ten(dm.phongBan, f.phong_ban_id)],
                  ['Khu vực', ten(dm.khuVuc, f.khu_vuc_id)], ['Chức danh', ten(dm.chucDanh, f.chuc_danh_id)], ['Quản lý trực tiếp', ten(dsQl, f.quan_ly_id, 'ho_ten')], ['Email công vụ', f.email],
                  ['Vai trò', dsVaiTro.find((v) => v.ma === f.vai_tro)?.ten
                    + (Object.keys(gonQuyenRieng(f.quyen_rieng, dmQuyen.gocCua(f.vai_tro))).length && f.vai_tro !== 'quan_tri'
                      ? ` · ${Object.keys(gonQuyenRieng(f.quyen_rieng, dmQuyen.gocCua(f.vai_tro))).length} quyền riêng` : '')], ...(rt ? [['Loại hợp đồng', LOAI_HD[f.loai_hop_dong]], ['Lương', f.luong && tienVN(f.luong)]] : []),
                  ['Cấp tài khoản', f.cap_tai_khoan ? 'Có' : 'Không']].map(([k, v]) => (
                  <div key={k} className="flex justify-between border-b border-slate-100 py-1.5"><dt className="text-slate-500">{k}</dt><dd className="font-semibold">{v || '—'}</dd></div>
                ))}
              </dl>
            </section>
          </>}

          <div className="the flex flex-wrap items-center justify-between gap-3 p-4">
            {buoc > 0 ? <button onClick={() => { setBuoc(buoc - 1); lenDau(); }} className="nut nut-phu !bg-accent-50 !text-navy-800"><ArrowLeft className="size-4" aria-hidden />Quay lại: Bước {buoc}</button> : <Link to="/nhan-vien" className="nut nut-phu">Huỷ</Link>}
            {luuNhapLuc && <span className="text-[13px] text-slate-500">Tự động lưu bản nháp lúc {gioCuaLuc(luuNhapLuc)}</span>}
            {buoc < 3 ? <button onClick={tiep} className="nut nut-chinh">Tiếp tục: Bước {buoc + 2} ({BUOC[buoc + 1][0]})<ArrowRight className="size-4" aria-hidden /></button>
              : <button onClick={luu} disabled={dangGui} className="nut nut-chinh">{dangGui ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Check className="size-4" aria-hidden />}Lưu hồ sơ nhân sự</button>}
          </div>
        </div>

        <aside className="h-fit space-y-4 xl:sticky xl:top-6">
          <div className="the overflow-hidden">
            <div className="relative flex flex-col items-center bg-accent-50 px-6 py-8 text-center">
              <span className="absolute right-3 top-3 rounded bg-accent-600 px-2 py-0.5 text-[10px] font-bold uppercase text-white">Dự thảo hồ sơ</span>
              <ChuCai chu={chuCaiDau(f.ho_ten) || '?'} co="vua" toi />
              <div className="mt-3 text-lg font-semibold">{f.ho_ten || 'Chưa nhập tên'}</div>
              <div className="text-[13px] text-accent-600">{f.email || '—'}</div>
              <div className="text-xs text-slate-500">Mã NV dự kiến: tự sinh khi lưu</div>
            </div>
            <div className="px-5 py-4">
              <div className="mb-1 flex justify-between text-[11px] font-bold uppercase"><span className="text-slate-500">Tiến độ tiếp nhận</span><span className="text-accent-600">{tienDo}% hoàn tất</span></div>
              <div className="h-1.5 rounded-full bg-slate-100"><div className="h-1.5 rounded-full bg-accent-600" style={{ width: `${tienDo}%` }} /></div>
            </div>
            <dl className="divide-y divide-slate-100 px-5 pb-4 text-[13px]">
              {[['Bộ phận tiếp nhận', ten(dm.phongBan, f.phong_ban_id)], ['Chức vụ phụ trách', ten(dm.chucDanh, f.chuc_danh_id)], ['Quản lý trực tiếp', ten(dsQl, f.quan_ly_id, 'ho_ten')],
                ...(rt ? [['Mức lương cam kết', f.luong && tienVN(f.luong)], ['Loại hợp đồng', LOAI_HD[f.loai_hop_dong]]] : [])].map(([k, v]) => (
                <div key={k} className="flex justify-between gap-4 py-2"><dt className="text-slate-500">{k}:</dt><dd className="text-right font-semibold">{v || '—'}</dd></div>
              ))}
            </dl>
            <div className="mx-5 mb-5 flex gap-3 rounded bg-slate-50 p-3 text-[13px]">
              <Lightbulb className="size-5 shrink-0 text-accent-600" aria-hidden />
              <span><b>Gợi ý:</b> {['Họ tên là bắt buộc; CCCD và địa chỉ chỉ người có quyền mới thấy.', 'Chọn quản lý trực tiếp để hồ sơ hiện đúng "Báo cáo trực tiếp".',
                'Có email công vụ thì cấp được tài khoản đăng nhập ngay.', 'Kiểm tra lại rồi bấm Lưu — toàn bộ hồ sơ lưu trong một lần.'][buoc]}</span>
            </div>
          </div>
        </aside>
      </div>
      {mk && <MatKhauTam kq={mk} dong={() => dieuHuong(`/nhan-vien/${mk.id}`)} />}
    </div>
  );
}
