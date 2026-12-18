import { lazy, Suspense } from 'react';
import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { TuCapNhat } from './lib/capNhat';
import { AuthProvider, useAuth } from './lib/auth';
import { doiDuongCu } from './lib/duong';
import AppLayout from './layouts/AppLayout';
import LoiTaiPhien from './components/LoiTaiPhien';
import DangNhap from './pages/DangNhap';
// Mỗi trang một mảnh mã, mở tới đâu tải tới đó (mảnh cũ mất sau deploy: lib/capNhat tự tải lại)
const trang = (tai, ten = 'default') => lazy(() => tai().then((m) => ({ default: m[ten] })));
const DangKyWorkspace = trang(() => import('./pages/DangKyWorkspace'));
const DatLaiMatKhau = trang(() => import('./pages/KhoiPhucMatKhau'), 'DatLaiMatKhau');
const DoiMatKhau = trang(() => import('./pages/KhoiPhucMatKhau'), 'DoiMatKhau');
const QuenMatKhau = trang(() => import('./pages/KhoiPhucMatKhau'), 'QuenMatKhau');
const TongQuan = trang(() => import('./pages/TongQuan'));
const DanhSachNhanVien = trang(() => import('./pages/DanhSachNhanVien'));
const HoSoNhanVien = trang(() => import('./pages/HoSoNhanVien'));
const ThemNhanVien = trang(() => import('./pages/ThemNhanVien'));
const DanhMucChucDanh = trang(() => import('./pages/DanhMucChucDanh'));
const ToChuc = trang(() => import('./pages/ToChuc'));
const PhanQuyen = trang(() => import('./pages/PhanQuyen'));
const NhatKy = trang(() => import('./pages/NhatKy'));
const ThungRac = trang(() => import('./pages/ThungRac'));
const DealKhongNguoiGiu = trang(() => import('./pages/DealKhongNguoiGiu'));
const CauHinhCongTy = trang(() => import('./pages/CauHinhCongTy'));
const QuyTrinh = trang(() => import('./pages/QuyTrinh'));
const ThueVung = trang(() => import('./pages/ThueVung'));
const NghiPhep = trang(() => import('./pages/NghiPhep'));
const BangLuong = trang(() => import('./pages/BangLuong'));
const LichLamViec = trang(() => import('./pages/LichLamViec'));
const ModulePage = trang(() => import('./pages/ModulePage'));
const ModuleTongQuan = trang(() => import('./pages/ModuleTongQuan'));
const ModuleBaoCao = trang(() => import('./pages/ModuleBaoCao'));
const ModuleCaiDat = trang(() => import('./pages/ModuleCaiDat'));
const ModuleKpi = trang(() => import('./pages/ModuleKpi'));
const HangHoa = trang(() => import('./pages/HangHoa'));
const ChungTuDs = trang(() => import('./pages/ChungTuDs'));
const ChungTuChiTiet = trang(() => import('./pages/ChungTuChiTiet'));
const KhachHang = trang(() => import('./pages/KhachHang'));
const ChiTietKhach = trang(() => import('./pages/KhachHang'), 'ChiTietKhach');
const ModuleTheoDoi = trang(() => import('./pages/ModuleTheoDoi'));
const QuanLyPhatSinh = trang(() => import('./pages/QuanLyPhatSinh'));
const ViecTheoVai = trang(() => import('./pages/ViecTheoVai'));
const DuAnHan = trang(() => import('./pages/DuAnHan'));
const DuAnTongQuan = trang(() => import('./pages/DuAnTongQuan'));
const DuAnChiTiet = trang(() => import('./pages/DuAnChiTiet'));
const LichHen = trang(() => import('./pages/LichHen'));
const LichLapTuan = trang(() => import('./pages/LichLapTuan'));
const DieuPhoiLap = trang(() => import('./pages/DieuPhoiLap'));
const KeHoachXuong = trang(() => import('./pages/KeHoachXuong'));
const MuaHang = trang(() => import('./pages/MuaHang'));
const Kho = trang(() => import('./pages/Kho'));
const KeToan = trang(() => import('./pages/KeToan'));
const KeHoachTuan = trang(() => import('./pages/KeHoachTuan'));
const MangXaHoi = trang(() => import('./pages/MangXaHoi'));
const ThietKeLuong = trang(() => import('./pages/ThietKeLuong'));
const KetNoiClaude = trang(() => import('./pages/KetNoiClaude'));
const ChoPhepKetNoi = trang(() => import('./pages/KetNoiClaude'), 'ChoPhepKetNoi');
const BaoCaoNgay = trang(() => import('./pages/BaoCaoNgay'));
const KienThuc = trang(() => import('./pages/KienThuc'));

function CanDangNhap({ children, choPhepDoiMk }) {
  const { toi, dangTai, loiTai, napToi, dangXuat } = useAuth();
  const loc = useLocation();
  if (dangTai) return (
    <div role="status" className="flex h-full flex-col items-center justify-center gap-4">
      <span className="grid size-12 animate-pulse place-items-center rounded-2xl bg-gradient-to-br from-accent-600 to-cham-500 text-lg font-extrabold text-white shadow-[0_10px_24px_-8px_rgba(79,70,229,.6)]">Q</span>
      <span className="text-[13px] font-medium text-slate-500">Đang mở QLCV2…</span>
    </div>
  );
  // K3: máy chủ tạm không đọc được quyền (503) / mất mạng: phiên còn nguyên → báo và cho thử lại, KHÔNG đá ra đăng nhập
  if (!toi && loiTai) return <LoiTaiPhien loi={loiTai} thuLai={napToi} dangXuat={dangXuat} />;
  // đăng nhập xong quay lại đúng trang đang mở (vd trang cho phép kết nối Claude)
  if (!toi) return <Navigate to={`/login?next=${encodeURIComponent(loc.pathname + loc.search)}`} replace />;
  // đang dùng mật khẩu tạm: DB đã chặn mọi dữ liệu → chỉ cho vào trang đổi mật khẩu
  if (toi.phai_doi_mat_khau && !choPhepDoiMk) return <Navigate to="/change-password" replace />;
  return children;
}

/** Link cũ (tiếng Việt: /nhan-vien, /m/crm?mo=…) → đường mới, giữ cả #… (token Supabase); đường lạ → Tổng quan. */
function ChuyenDuongCu() {
  const { pathname, search, hash } = useLocation();
  // trang chính sách là HTML tĩnh riêng; lỡ máy chủ chưa có luật chuyển thì tải hẳn trang đó
  if (pathname === '/privacy' || pathname === '/data-deletion') { window.location.replace(`${pathname}.html`); return null; }
  const moi = doiDuongCu(pathname, search);
  return <Navigate to={moi ? `${moi}${hash}` : '/dashboard'} replace />;
}

export default function App() {
  return (
    <BrowserRouter>
      <TuCapNhat />
      <AuthProvider>
        <Suspense fallback={null}>
        <Routes>
          <Route path="/login" element={<DangNhap />} />
          <Route path="/signup" element={<DangKyWorkspace />} />
          <Route path="/forgot-password" element={<QuenMatKhau />} />
          <Route path="/reset-password" element={<DatLaiMatKhau />} />
          <Route path="/oauth/consent" element={<CanDangNhap><ChoPhepKetNoi /></CanDangNhap>} />
          <Route path="/change-password" element={<CanDangNhap choPhepDoiMk><DoiMatKhau /></CanDangNhap>} />
          <Route element={<CanDangNhap><AppLayout /></CanDangNhap>}>
            <Route path="/dashboard" element={<TongQuan />} />
            <Route path="/employees" element={<DanhSachNhanVien />} />
            <Route path="/employees/new" element={<ThemNhanVien />} />
            <Route path="/employees/:id" element={<HoSoNhanVien />} />
            <Route path="/job-titles" element={<DanhMucChucDanh />} />
            <Route path="/organization" element={<ToChuc />} />
            <Route path="/roles" element={<PhanQuyen />} />
            <Route path="/audit-log" element={<NhatKy />} />
            <Route path="/trash" element={<ThungRac />} />
            <Route path="/settings" element={<CauHinhCongTy />} />
            <Route path="/tax" element={<ThueVung />} />
            <Route path="/leave" element={<NghiPhep />} />
            <Route path="/payroll" element={<BangLuong />} />
            <Route path="/calendar" element={<LichLamViec />} />
            <Route path="/workflows" element={<QuyTrinh />} />
            <Route path="/modules/marketing/social" element={<MangXaHoi />} />
            <Route path="/modules/:ma/dashboard" element={<ModuleTongQuan />} />
            <Route path="/modules/:ma/reports" element={<ModuleBaoCao />} />
            <Route path="/modules/:ma/settings" element={<ModuleCaiDat />} />
            <Route path="/modules/:ma/kpi" element={<ModuleKpi />} />
            <Route path="/modules/crm/products" element={<HangHoa />} />
            <Route path="/modules/crm/quotes" element={<ChungTuDs loai="bao_gia" />} />
            <Route path="/modules/crm/orders" element={<ChungTuDs loai="don_hang" />} />
            <Route path="/modules/crm/invoices" element={<ChungTuDs loai="hoa_don" />} />
            <Route path="/modules/crm/debts" element={<ChungTuDs loai="cong_no" />} />
            <Route path="/modules/crm/docs/:id" element={<ChungTuChiTiet />} />
            <Route path="/modules/:ma/customers" element={<KhachHang />} />
            <Route path="/modules/:ma/customers/:id" element={<ChiTietKhach />} />
            <Route path="/modules/:ma/watch" element={<ModuleTheoDoi />} />
            {/* 265: Quản lý phát sinh về phân hệ Dự án (mọi module trong chuỗi); đường CRM cũ chuyển sang, đường theo module giữ cho link cũ */}
            <Route path="/projects" element={<DuAnTongQuan />} />
            <Route path="/projects/changes" element={<QuanLyPhatSinh che="du_an" />} />
            <Route path="/projects/tasks" element={<ViecTheoVai />} />   {/* 420: việc của tôi / tôi giao / tôi giám sát */}
            <Route path="/projects/deadlines" element={<DuAnHan />} />   {/* 445: hạn sắp tới / đề nghị đổi hạn / lịch sử gia hạn */}
            <Route path="/projects/:deal" element={<DuAnChiTiet />} />   {/* 285: chi tiết một dự án (deal → Sản xuất → Lắp đặt) */}
            <Route path="/modules/crm/changes" element={<Navigate to="/projects/changes" replace />} />
            <Route path="/modules/:ma/changes" element={<QuanLyPhatSinh />} />
            <Route path="/modules/:ma/tasks" element={<QuanLyPhatSinh che="viec" />} />
            <Route path="/modules/crm/events" element={<LichHen />} />
            <Route path="/modules/crm/unassigned" element={<DealKhongNguoiGiu />} />   {/* 487: chỉ quản trị HST */}
            <Route path="/modules/ldvc/schedule" element={<LichLapTuan />} />
            <Route path="/modules/ldvc/dispatch" element={<DieuPhoiLap />} />
            <Route path="/modules/san_xuat/plan" element={<KeHoachXuong />} />
            <Route path="/purchasing" element={<MuaHang />} />
            <Route path="/inventory" element={<Kho />} />
            <Route path="/ke-toan" element={<KeToan />} />
            <Route path="/modules/ke_hoach/week" element={<KeHoachTuan />} />
            <Route path="/modules/crm/my-tasks" element={<Navigate to="/modules/crm/tasks?mine=1" replace />} />
            <Route path="/modules/:ma" element={<ModulePage />} />
            <Route path="/workflows/:id" element={<ThietKeLuong />} />
            <Route path="/integrations/claude" element={<KetNoiClaude />} />
            <Route path="/daily-reports" element={<BaoCaoNgay />} />
            <Route path="/kien-thuc" element={<KienThuc />} />
          </Route>
          {/* ngoài lớp đăng nhập: link cũ trong email đặt lại mật khẩu mở khi chưa đăng nhập */}
          <Route path="*" element={<ChuyenDuongCu />} />
        </Routes>
        </Suspense>
      </AuthProvider>
    </BrowserRouter>
  );
}
