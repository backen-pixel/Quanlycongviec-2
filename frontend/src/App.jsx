import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { TuCapNhat } from './lib/capNhat';
import { AuthProvider, useAuth } from './lib/auth';
import { doiDuongCu } from './lib/duong';
import AppLayout from './layouts/AppLayout';
import LoiTaiPhien from './components/LoiTaiPhien';
import DangNhap from './pages/DangNhap';
import DangKyWorkspace from './pages/DangKyWorkspace';
import { DatLaiMatKhau, DoiMatKhau, QuenMatKhau } from './pages/KhoiPhucMatKhau';
import TongQuan from './pages/TongQuan';
import DanhSachNhanVien from './pages/DanhSachNhanVien';
import HoSoNhanVien from './pages/HoSoNhanVien';
import ThemNhanVien from './pages/ThemNhanVien';
import DanhMucChucDanh from './pages/DanhMucChucDanh';
import ToChuc from './pages/ToChuc';
import PhanQuyen from './pages/PhanQuyen';
import NhatKy from './pages/NhatKy';
import ThungRac from './pages/ThungRac';
import DealKhongNguoiGiu from './pages/DealKhongNguoiGiu';
import CauHinhCongTy from './pages/CauHinhCongTy';
import QuyTrinh from './pages/QuyTrinh';
import ThueVung from './pages/ThueVung';
import NghiPhep from './pages/NghiPhep';
import BangLuong from './pages/BangLuong';
import LichLamViec from './pages/LichLamViec';
import ModulePage from './pages/ModulePage';
import ModuleTongQuan from './pages/ModuleTongQuan';
import ModuleBaoCao from './pages/ModuleBaoCao';
import ModuleCaiDat from './pages/ModuleCaiDat';
import ModuleKpi from './pages/ModuleKpi';
import HangHoa from './pages/HangHoa';
import ChungTuDs from './pages/ChungTuDs';
import ChungTuChiTiet from './pages/ChungTuChiTiet';
import KhachHang, { ChiTietKhach } from './pages/KhachHang';
import ModuleTheoDoi from './pages/ModuleTheoDoi';
import QuanLyPhatSinh from './pages/QuanLyPhatSinh';
import ViecTheoVai from './pages/ViecTheoVai';
import DuAnHan from './pages/DuAnHan';
import DuAnTongQuan from './pages/DuAnTongQuan';
import DuAnChiTiet from './pages/DuAnChiTiet';
import LichHen from './pages/LichHen';
import LichLapTuan from './pages/LichLapTuan';
import DieuPhoiLap from './pages/DieuPhoiLap';
import KeHoachXuong from './pages/KeHoachXuong';
import MuaHang from './pages/MuaHang';
import Kho from './pages/Kho';
import KeToan from './pages/KeToan';
import KeHoachTuan from './pages/KeHoachTuan';
import MangXaHoi from './pages/MangXaHoi';
import ThietKeLuong from './pages/ThietKeLuong';
import KetNoiClaude, { ChoPhepKetNoi } from './pages/KetNoiClaude';
import BaoCaoNgay from './pages/BaoCaoNgay';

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
          </Route>
          {/* ngoài lớp đăng nhập: link cũ trong email đặt lại mật khẩu mở khi chưa đăng nhập */}
          <Route path="*" element={<ChuyenDuongCu />} />
        </Routes>
      </AuthProvider>
    </BrowserRouter>
  );
}
