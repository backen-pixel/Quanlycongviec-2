import { useState } from 'react';
import { Link, Navigate, useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowRight, Eye, EyeOff, GitBranch, History, IdCard, LayoutGrid, Loader2, Lock, ShieldCheck, Smartphone } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { loiCua } from '../lib/api';
import { useSucKhoe } from '../lib/useSucKhoe';
import { BaoLoi } from '../components/HuyHieu';

// Bố cục theo màn Stitch "Đăng nhập hệ thống ERP". Chỉ nêu tính năng THẬT — không SLA / lời khen bịa.
const DIEM = [
  { icon: GitBranch, tieuDe: 'Phân cấp nhiều hệ sinh thái', moTa: 'Hệ sinh thái → công ty → phòng ban, khu vực → nhân viên; dữ liệu mỗi hệ sinh thái cách ly ngay trong cơ sở dữ liệu.' },
  { icon: ShieldCheck, tieuDe: 'Phân quyền theo vai trò', moTa: 'Ma trận quyền riêng cho từng hệ sinh thái, kiểm ở cơ sở dữ liệu chứ không chỉ ẩn nút.' },
  { icon: History, tieuDe: 'Nhật ký kiểm toán', moTa: 'Mọi thay đổi và mỗi lần xem lương, CCCD đều được ghi lại.' },
];

function SSO({ ten, logo }) {
  return (
    <button type="button" disabled title="Chưa bật đăng nhập một lần (SSO)"
      className="flex h-12 w-full cursor-not-allowed items-center justify-center gap-3 rounded bg-slate-100 font-semibold text-slate-400">
      {logo}{ten}<span className="rounded bg-white px-1.5 py-0.5 text-[10px] font-semibold uppercase text-slate-500">Chưa bật</span>
    </button>
  );
}

export default function DangNhap() {
  const { toi, dangNhap } = useAuth();
  const dieuHuong = useNavigate();
  // chỉ nhận đường dẫn nội bộ (/…, không //…) để không thành chỗ chuyển hướng ra ngoài
  const t = useSearchParams()[0].get('next');
  const tiep = t && /^\/(?![/\\])/.test(t) ? t : '/dashboard';
  const { online, ms } = useSucKhoe();
  const [email, setEmail] = useState('');
  const [matKhau, setMatKhau] = useState('');
  const [ghiNho, setGhiNho] = useState(true);
  const [hien, setHien] = useState(false);
  const [dangGui, setDangGui] = useState(false);
  const [loi, setLoi] = useState('');

  if (toi) return <Navigate to={tiep} replace />;

  async function gui(e) {
    e.preventDefault();
    setLoi(''); setDangGui(true);
    try {
      await dangNhap(email, matKhau, ghiNho);
      dieuHuong(tiep, { replace: true });
    } catch (err) {
      setLoi(loiCua(err));
    } finally {
      setDangGui(false);
    }
  }

  return (
    <div className="flex min-h-full items-stretch justify-center bg-slate-50 lg:p-6">
      <div className="flex w-full max-w-[1500px] overflow-hidden bg-white lg:rounded-lg lg:border lg:border-slate-200 lg:shadow-[0_20px_25px_-5px_rgba(15,23,42,.1)]">
        <section className="hidden flex-1 flex-col justify-center gap-8 bg-gradient-to-br from-[#1e3a8a] via-navy-900 to-[#0b1222] p-14 text-white lg:flex">
          <div className="flex items-center gap-4">
            <span className="flex size-14 items-center justify-center rounded-lg bg-accent-600"><LayoutGrid className="size-7" aria-hidden /></span>
            <span><span className="block text-4xl font-bold tracking-[-0.02em]">QLCV2</span><span className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-300">Enterprise cloud suite</span></span>
          </div>
          <div>
            <h2 className="max-w-xl text-4xl font-bold leading-tight tracking-[-0.02em]">Nền tảng quản trị nhân sự cho nhiều công ty, một nơi.</h2>
            <p className="mt-4 max-w-xl text-lg text-slate-300">Hồ sơ nhân viên, cơ cấu tổ chức, phân quyền và nhật ký kiểm toán cho cả hệ sinh thái doanh nghiệp.</p>
          </div>
          <ul className="max-w-2xl space-y-3">
            {DIEM.map(({ icon: Icon, tieuDe, moTa }) => (
              <li key={tieuDe} className="flex gap-4 rounded-lg bg-white/5 p-5 ring-1 ring-white/10">
                <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-white/10"><Icon className="size-5" aria-hidden /></span>
                <span><span className="block text-lg font-semibold">{tieuDe}</span><span className="text-slate-300">{moTa}</span></span>
              </li>
            ))}
          </ul>
          <div className="max-w-2xl rounded-lg bg-black/20 p-5 ring-1 ring-white/10">
            <div className="flex items-center justify-between text-sm">
              <span className="flex items-center gap-2 font-semibold uppercase tracking-wider">
                <span className={`size-2.5 rounded-full ${online === false ? 'bg-red-400' : 'bg-emerald-400'}`} aria-hidden />
                {online === false ? 'Mất kết nối máy chủ' : 'Hệ thống trực tuyến'}
              </span>
              {ms != null && <span className="so text-slate-300">Phản hồi {ms}ms</span>}
            </div>
          </div>
        </section>

        <section className="flex flex-1 items-center justify-center px-6 py-12 sm:px-12">
          <form onSubmit={gui} className="w-full max-w-lg">
            <span className="mb-5 inline-flex items-center gap-1.5 rounded-full bg-accent-50 px-3 py-1 text-xs font-semibold text-accent-700">
              <ShieldCheck className="size-3.5" aria-hidden /> Cổng đăng nhập bảo mật
            </span>
            <h1 className="mb-2 text-[32px] font-bold leading-10 tracking-[-0.02em]">Đăng nhập vào hệ thống</h1>
            <p className="mb-8 text-[15px] text-slate-500">Chào mừng trở lại! Vui lòng nhập thông tin xác thực doanh nghiệp của bạn.</p>

            <div className="space-y-3">
              <SSO ten="Đăng nhập bằng Microsoft Entra ID / 365" logo={<span className="grid size-4 grid-cols-2 gap-px" aria-hidden><i className="bg-[#f25022]" /><i className="bg-[#7fba00]" /><i className="bg-[#00a4ef]" /><i className="bg-[#ffb900]" /></span>} />
              <SSO ten="Đăng nhập với Google Workspace SSO" logo={<span className="font-bold text-[#4285f4]" aria-hidden>G</span>} />
            </div>
            <div className="my-7 flex items-center gap-4"><span className="h-px flex-1 bg-slate-200" /><span className="nhan-nho">Hoặc đăng nhập bằng tài khoản QLCV2</span><span className="h-px flex-1 bg-slate-200" /></div>

            <div className="mb-5"><BaoLoi>{loi}</BaoLoi></div>
            <label className="mb-5 block">
              <span className="nhan-truong !text-[13px]">Email doanh nghiệp</span>
              <span className="relative block">
                <IdCard className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
                <input type="email" required autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)}
                  placeholder="nguyen.van.a@congty.vn" className="o-nhap !h-12 pl-10" />
              </span>
            </label>
            <label className="mb-5 block">
              <span className="mb-1 flex items-center justify-between">
                <span className="nhan-truong !mb-0 !text-[13px]">Mật khẩu</span>
                <Link to="/forgot-password" className="text-[13px] font-semibold text-accent-600 hover:underline">Quên mật khẩu?</Link>
              </span>
              <span className="relative block">
                <Lock className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
                <input type={hien ? 'text' : 'password'} required autoComplete="current-password" value={matKhau}
                  onChange={(e) => setMatKhau(e.target.value)} className="o-nhap !h-12 pl-10 pr-11" />
                <button type="button" onClick={() => setHien(!hien)} aria-label={hien ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'}
                  className="absolute inset-y-0 right-0 px-3 text-slate-500 hover:text-slate-700">
                  {hien ? <EyeOff className="size-4" /> : <Eye className="size-4" />}
                </button>
              </span>
            </label>
            <label className="mb-4 flex items-center gap-2.5 text-[15px]">
              <input type="checkbox" checked={ghiNho} onChange={(e) => setGhiNho(e.target.checked)} className="size-4 accent-accent-600" /> Ghi nhớ đăng nhập trên thiết bị này
            </label>
            <div className="mb-8 flex items-center justify-between rounded bg-slate-100 px-4 py-3 text-[13px] text-slate-500">
              <span className="flex items-center gap-2"><Smartphone className="size-4" aria-hidden /> Xác thực 2 lớp (TOTP)</span>
              <span className="rounded bg-white px-1.5 py-0.5 text-[10px] font-semibold uppercase">Chưa bật</span>
            </div>
            <button disabled={dangGui} className="nut nut-chinh !h-14 w-full text-base">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />} Đăng nhập vào Workspace <ArrowRight className="size-5" aria-hidden />
            </button>
            <p className="mt-6 text-center text-[15px] text-slate-600">
              Doanh nghiệp chưa có tài khoản? <Link to="/signup" className="font-semibold text-accent-600 hover:underline">Đăng ký Workspace mới tại đây</Link>
            </p>
            {/* trang tĩnh ngoài React: tải hẳn trang, không dùng Link */}
            <p className="mt-3 text-center text-[13px] text-slate-500">
              <a href="/privacy" className="hover:underline">Chính sách bảo mật</a> · <a href="/data-deletion" className="hover:underline">Xoá dữ liệu</a>
            </p>
          </form>
        </section>
      </div>
    </div>
  );
}
