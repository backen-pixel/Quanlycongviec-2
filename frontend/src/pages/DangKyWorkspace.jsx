import { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import {
  ArrowRight, Building2, CheckCircle2, Eye, EyeOff, LayoutGrid, Link2, Loader2, Lock, Mail, MailCheck, Phone, Receipt,
  Settings2, ShieldCheck, Truck, User, UserCog, Users, Wallet, Warehouse, BarChart3,
} from 'lucide-react';
import api, { loiCua, luuPhien } from '../lib/api';
import { useAuth } from '../lib/auth';
import { BaoLoi } from '../components/HuyHieu';

// Chỉ hrm + rbac đã có thật; còn lại hiện đúng như Stitch nhưng khoá "Sắp có".
const PHAN_HE = [
  { ma: 'hrm', icon: Users, ten: 'Quản trị Nhân sự (HRM)', moTa: 'Sơ đồ tổ chức, hồ sơ, hợp đồng lao động & vòng đời nhân viên.' },
  { ma: 'rbac', icon: ShieldCheck, ten: 'Phân quyền & RBAC', moTa: 'Ma trận quyền theo vai trò, riêng cho từng hệ sinh thái.' },
  { ma: 'cham_cong', icon: Wallet, ten: 'Chấm công & Bảng lương', moTa: 'Ca kíp, máy chấm công và quyết toán lương.', sapCo: true },
  { ma: 'kho', icon: Warehouse, ten: 'Quản lý Kho bãi & Vật tư', moTa: 'Xuất nhập tồn đa kho, mã vạch, lô hạn dùng.', sapCo: true },
  { ma: 'tai_chinh', icon: BarChart3, ten: 'Báo cáo Tài chính', moTa: 'Dòng tiền, cân đối kế toán, P&L.', sapCo: true },
  { ma: 'van_tai', icon: Truck, ten: 'Vận tải & Chuỗi cung ứng', moTa: 'Giao nhận, phân phối đơn hàng.', sapCo: true },
];
const BUOC = [['Doanh nghiệp & Workspace', Building2], ['Quản trị viên cấp cao', UserCog], ['Gói giải pháp ban đầu', LayoutGrid], ['Hoàn tất & Kích hoạt', Settings2]];

/** Thước đo độ mạnh mật khẩu theo luật backend: ≥10 ký tự, chữ hoa, số, ký hiệu. */
export function DoManhMatKhau({ mk }) {
  const diem = [mk.length >= 10, /[A-Z]/.test(mk) && /[a-z]/.test(mk), /[0-9]/.test(mk), /[^A-Za-z0-9]/.test(mk)].filter(Boolean).length;
  const [nhan, mau] = [['Rất yếu', 'bg-red-500'], ['Yếu', 'bg-red-500'], ['Trung bình', 'bg-amber-500'], ['Khá', 'bg-amber-500'], ['Mạnh', 'bg-emerald-500']][diem];
  return (
    <div>
      <div className="mb-1 flex justify-between text-xs"><span className="text-slate-500">Độ bảo mật mật khẩu:</span><span className="font-semibold">{mk ? nhan : '—'}</span></div>
      <div className="grid grid-cols-4 gap-1">{[0, 1, 2, 3].map((i) => <span key={i} className={clsx('h-1.5 rounded-full', i < diem ? mau : 'bg-slate-200')} />)}</div>
    </div>
  );
}

function O({ nhan, icon: Icon, batBuoc, children, phai, ghiChu }) {
  return (
    <label className="block">
      <span className="mb-1 flex items-center justify-between"><span className="nhan-truong !mb-0 !text-[13px]">{nhan}{batBuoc && <span className="text-red-600"> *</span>}</span>{phai}</span>
      <span className="relative block">
        {Icon && <Icon className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />}
        {children}
      </span>
      {ghiChu}
    </label>
  );
}

const oNhap = 'o-nhap !h-12 !border-slate-200 !bg-slate-50 pl-10';

export default function DangKyWorkspace() {
  const { taiToi } = useAuth();
  const dieuHuong = useNavigate();
  const [f, setF] = useState({ ten: '', ma: '', ma_so_thue: '', quy_mo: '1 - 50 nhân sự', nganh_nghe: 'Nội thất & Xây dựng',
    ho_ten: '', email: '', so_dien_thoai: '', password: '', password2: '', phan_he: ['hrm', 'rbac'], dong_y: false });
  const [hien, setHien] = useState(false);
  const [kiemMa, setKiemMa] = useState(null);
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const [canXacNhan, setCanXacNhan] = useState(false);
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value });

  // gợi ý mã từ tên doanh nghiệp (bỏ dấu, gạch nối) — người dùng sửa được
  const goiYMa = (ten) => ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 30);
  useEffect(() => {
    if (!f.ma) { setKiemMa(null); return undefined; }
    const t = setTimeout(() => api.get('/auth/kiem-ma', { params: { ma: f.ma } }).then((r) => setKiemMa(r.data)).catch(() => setKiemMa(null)), 400);
    return () => clearTimeout(t);
  }, [f.ma]);

  async function gui(e) {
    e.preventDefault(); setLoi('');
    if (f.password !== f.password2) { setLoi('Hai mật khẩu không khớp'); return; }
    if (!f.dong_y) { setLoi('Cần đồng ý điều khoản'); return; }
    setDangGui(true);
    try {
      const { password2, ...gui_ } = f;
      const { data } = await api.post('/auth/dang-ky', gui_);
      if (data.can_xac_nhan) setCanXacNhan(true);
      else { luuPhien(data); await taiToi(); dieuHuong('/tong-quan', { replace: true }); }
    } catch (err) { setLoi(loiCua(err)); window.scrollTo({ top: 0, behavior: 'smooth' }); }
    setDangGui(false);
  }
  const buoc = canXacNhan ? 3 : f.ho_ten && f.email ? 1 : 0;

  return (
    <div className="min-h-full bg-slate-50 pb-12">
      <header className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 bg-white px-6 py-4 sm:rounded-b-lg">
        <span className="flex items-center gap-3">
          <span className="flex size-10 items-center justify-center rounded bg-navy-900 text-white"><LayoutGrid className="size-5" aria-hidden /></span>
          <span className="leading-5"><span className="block text-lg font-bold">QLCV2</span><span className="text-[11px] font-semibold uppercase tracking-[0.15em] text-slate-500">Enterprise platform</span></span>
        </span>
        <span className="text-sm text-slate-600">Đã có tài khoản? <Link to="/dang-nhap" className="font-semibold text-accent-600">Đăng nhập ngay →</Link></span>
      </header>

      <ol className="mx-auto mt-4 grid max-w-6xl grid-cols-2 gap-4 px-6 md:grid-cols-4">
        {BUOC.map(([ten, Icon], i) => (
          <li key={ten} className="flex flex-col items-center gap-2 text-center">
            <span className={clsx('flex size-12 items-center justify-center rounded-lg', i <= buoc ? 'bg-accent-600 text-white' : 'bg-white text-slate-500 ring-1 ring-slate-200')}><Icon className="size-5" aria-hidden /></span>
            <span className={clsx('text-[13px] font-semibold', i === buoc ? 'text-accent-700' : 'text-slate-600')}>Bước {i + 1}: {ten}</span>
          </li>
        ))}
      </ol>

      <div className="mx-auto mt-6 max-w-6xl px-4">
        <div className="the overflow-hidden">
          <div className="h-1.5 bg-gradient-to-r from-accent-600 to-navy-900" />
          {canXacNhan ? (
            <div className="px-6 py-16 text-center">
              <MailCheck className="mx-auto mb-4 size-12 text-emerald-600" aria-hidden />
              <h1 className="text-2xl font-bold">Workspace "{f.ten}" đã được tạo</h1>
              <p className="mx-auto mt-2 max-w-lg text-slate-600">Mở thư xác nhận gửi tới <b>{f.email}</b>, bấm liên kết trong thư rồi đăng nhập để bắt đầu.</p>
              <Link to="/dang-nhap" className="nut nut-chinh mt-6">Tới trang đăng nhập</Link>
            </div>
          ) : (
            <form onSubmit={gui} className="space-y-10 p-6 md:p-10">
              <div className="flex flex-wrap items-start justify-between gap-4">
                <div>
                  <span className="nhan-nho flex items-center gap-1.5 !text-accent-600"><CheckCircle2 className="size-4" aria-hidden />Khởi tạo workspace đa công ty</span>
                  <h1 className="mt-2 text-[32px] font-bold leading-10 tracking-[-0.02em]">Khởi tạo Workspace Doanh nghiệp của bạn</h1>
                  <p className="mt-2 max-w-2xl text-[15px] text-slate-600">Mỗi workspace là một hệ sinh thái riêng: dữ liệu cách ly hoàn toàn với doanh nghiệp khác, bạn là quản trị cao nhất.</p>
                </div>
              </div>
              <BaoLoi>{loi}</BaoLoi>

              <section>
                <h2 className="mb-5 flex items-center gap-3 text-lg font-semibold"><span className="flex size-8 items-center justify-center rounded-full bg-accent-50 text-sm text-accent-700">01</span>Thiết lập định danh Workspace</h2>
                <div className="grid gap-5 md:grid-cols-2">
                  <O nhan="Tên doanh nghiệp / Tổ chức chính thức" icon={Building2} batBuoc>
                    <input required value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value, ma: f.ma && f.ma !== goiYMa(f.ten) ? f.ma : goiYMa(e.target.value) })} placeholder="Công ty Cổ phần Nội thất Alpha" className={oNhap} />
                  </O>
                  <O nhan="Mã định danh Workspace" icon={Link2} batBuoc
                    ghiChu={kiemMa && <span className={clsx('mt-1.5 block text-xs font-medium', kiemMa.hop_le ? 'text-emerald-700' : 'text-red-600')}>{kiemMa.hop_le ? `✓ Mã "${f.ma}" dùng được` : kiemMa.loi}</span>}>
                    <input required value={f.ma} onChange={doi('ma')} placeholder="alpha-corp" className={oNhap} />
                  </O>
                  <O nhan="Mã số thuế (MST) / Số ĐKKD" icon={Receipt}><input value={f.ma_so_thue} onChange={doi('ma_so_thue')} className={oNhap} /></O>
                  <div className="grid grid-cols-2 gap-3">
                    <O nhan="Quy mô nhân sự"><select value={f.quy_mo} onChange={doi('quy_mo')} className="o-nhap !h-12 !border-slate-200 !bg-slate-50">
                      {['1 - 50 nhân sự', '50 - 200 nhân sự', '200 - 1000 nhân sự', 'Trên 1000 nhân sự'].map((x) => <option key={x}>{x}</option>)}</select></O>
                    <O nhan="Ngành nghề"><select value={f.nganh_nghe} onChange={doi('nganh_nghe')} className="o-nhap !h-12 !border-slate-200 !bg-slate-50">
                      {['Nội thất & Xây dựng', 'Sản xuất', 'Thương mại & Bán lẻ', 'Công nghệ & Phần mềm', 'Dịch vụ', 'Khác'].map((x) => <option key={x}>{x}</option>)}</select></O>
                  </div>
                </div>
              </section>

              <section className="border-t border-slate-200 pt-10">
                <h2 className="mb-5 flex flex-wrap items-center gap-3 text-lg font-semibold"><span className="flex size-8 items-center justify-center rounded-full bg-accent-50 text-sm text-accent-700">02</span>Thông tin Người đại diện / Quản trị viên cấp cao
                  <span className="rounded bg-[#ecfdf5] px-2 py-0.5 text-xs text-[#065f46]">Quản trị hệ sinh thái</span></h2>
                <div className="grid gap-5 md:grid-cols-3">
                  <O nhan="Họ và tên Quản trị viên" icon={User} batBuoc><input required value={f.ho_ten} onChange={doi('ho_ten')} className={oNhap} /></O>
                  <O nhan="Email công việc chính thức" icon={Mail} batBuoc><input type="email" required value={f.email} onChange={doi('email')} className={oNhap} /></O>
                  <O nhan="Số điện thoại liên hệ" icon={Phone}><input value={f.so_dien_thoai} onChange={doi('so_dien_thoai')} className={oNhap} /></O>
                </div>
                <div className="mt-5 grid gap-5 md:grid-cols-2">
                  <div className="space-y-2">
                    <O nhan="Mật khẩu bảo mật quản trị" icon={Lock} batBuoc>
                      <input type={hien ? 'text' : 'password'} required value={f.password} onChange={doi('password')} className={`${oNhap} pr-11`} />
                      <button type="button" onClick={() => setHien(!hien)} aria-label={hien ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'} className="absolute inset-y-0 right-0 px-3 text-slate-500">{hien ? <EyeOff className="size-4" /> : <Eye className="size-4" />}</button>
                    </O>
                    <DoManhMatKhau mk={f.password} />
                  </div>
                  <O nhan="Xác nhận lại mật khẩu" icon={ShieldCheck} batBuoc ghiChu={<span className="mt-1.5 block text-xs text-slate-500">Tối thiểu 10 ký tự, gồm chữ hoa, chữ số và ký hiệu đặc biệt.</span>}>
                    <input type={hien ? 'text' : 'password'} required value={f.password2} onChange={doi('password2')} className={oNhap} />
                  </O>
                </div>
              </section>

              <section className="border-t border-slate-200 pt-10">
                <h2 className="mb-1 flex items-center gap-3 text-lg font-semibold"><span className="flex size-8 items-center justify-center rounded-full bg-accent-50 text-sm text-accent-700">03</span>Lựa chọn phân hệ ưu tiên kích hoạt trước</h2>
                <p className="mb-5 ml-11 text-slate-500">Phân hệ "Sắp có" sẽ tự bật khi được phát hành.</p>
                <div className="grid gap-3 md:grid-cols-3">
                  {PHAN_HE.map(({ ma, icon: Icon, ten, moTa, sapCo }) => (
                    <label key={ma} className={clsx('flex gap-3 rounded p-4', sapCo ? 'cursor-not-allowed bg-slate-50 text-slate-400' : 'cursor-pointer bg-slate-100')}>
                      <input type="checkbox" disabled={sapCo} checked={f.phan_he.includes(ma)} className="mt-1 size-4 accent-accent-600"
                        onChange={(e) => setF({ ...f, phan_he: e.target.checked ? [...f.phan_he, ma] : f.phan_he.filter((x) => x !== ma) })} />
                      <span><span className="flex items-center gap-2 font-semibold"><Icon className="size-4" aria-hidden />{ten}{sapCo && <span className="rounded bg-white px-1.5 text-[10px] uppercase">Sắp có</span>}</span>
                        <span className="text-[13px]">{moTa}</span></span>
                    </label>
                  ))}
                </div>
              </section>

              <label className="flex gap-3 rounded bg-slate-100 p-4 text-[15px]">
                <input type="checkbox" checked={f.dong_y} onChange={doi('dong_y')} className="mt-1 size-4 accent-accent-600" />
                Tôi cam kết đại diện cho doanh nghiệp, đồng ý điều khoản dịch vụ và chính sách xử lý dữ liệu cá nhân theo Nghị định 13/2023/NĐ-CP.
              </label>
              <div className="flex justify-end">
                <button disabled={dangGui || kiemMa?.hop_le === false} className="nut nut-chinh !h-14 !px-8 text-base">
                  {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />} Tiến hành khởi tạo Workspace <ArrowRight className="size-5" aria-hidden />
                </button>
              </div>
            </form>
          )}
          <div className="flex flex-wrap justify-between gap-2 bg-slate-50 px-6 py-3 text-xs text-slate-500 md:px-10">
            <span>Dữ liệu mỗi workspace cách ly bằng khoá ngoại trong cơ sở dữ liệu</span><span>Mỗi lần xem lương / CCCD đều được ghi nhật ký</span>
          </div>
        </div>
      </div>
    </div>
  );
}
