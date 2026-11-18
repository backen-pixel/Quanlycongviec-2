import { BrowserRouter, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { AuthProvider, useAuth } from './lib/auth';
import AppLayout from './layouts/AppLayout';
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
import CauHinhCongTy from './pages/CauHinhCongTy';
import QuyTrinh from './pages/QuyTrinh';
import ThueVung from './pages/ThueVung';
import NghiPhep from './pages/NghiPhep';
import BangLuong from './pages/BangLuong';
import LichLamViec from './pages/LichLamViec';
import ModulePage from './pages/ModulePage';
import MangXaHoi from './pages/MangXaHoi';
import ThietKeLuong from './pages/ThietKeLuong';
import KetNoiClaude, { ChoPhepKetNoi } from './pages/KetNoiClaude';
import BaoCaoNgay from './pages/BaoCaoNgay';

function CanDangNhap({ children, choPhepDoiMk }) {
  const { toi, dangTai } = useAuth();
  const loc = useLocation();
  if (dangTai) return (
    <div role="status" className="flex h-full flex-col items-center justify-center gap-4">
      <span className="grid size-12 animate-pulse place-items-center rounded-2xl bg-gradient-to-br from-accent-600 to-cham-500 text-lg font-extrabold text-white shadow-[0_10px_24px_-8px_rgba(79,70,229,.6)]">Q</span>
      <span className="text-[13px] font-medium text-slate-500">Đang mở QLCV2…</span>
    </div>
  );
  // đăng nhập xong quay lại đúng trang đang mở (vd trang cho phép kết nối Claude)
  if (!toi) return <Navigate to={`/dang-nhap?tiep=${encodeURIComponent(loc.pathname + loc.search)}`} replace />;
  // đang dùng mật khẩu tạm: DB đã chặn mọi dữ liệu → chỉ cho vào trang đổi mật khẩu
  if (toi.phai_doi_mat_khau && !choPhepDoiMk) return <Navigate to="/doi-mat-khau" replace />;
  return children;
}

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/dang-nhap" element={<DangNhap />} />
          <Route path="/dang-ky" element={<DangKyWorkspace />} />
          <Route path="/quen-mat-khau" element={<QuenMatKhau />} />
          <Route path="/dat-lai-mat-khau" element={<DatLaiMatKhau />} />
          <Route path="/oauth/consent" element={<CanDangNhap><ChoPhepKetNoi /></CanDangNhap>} />
          <Route path="/doi-mat-khau" element={<CanDangNhap choPhepDoiMk><DoiMatKhau /></CanDangNhap>} />
          <Route element={<CanDangNhap><AppLayout /></CanDangNhap>}>
            <Route path="/tong-quan" element={<TongQuan />} />
            <Route path="/nhan-vien" element={<DanhSachNhanVien />} />
            <Route path="/nhan-vien/them" element={<ThemNhanVien />} />
            <Route path="/nhan-vien/:id" element={<HoSoNhanVien />} />
            <Route path="/chuc-danh" element={<DanhMucChucDanh />} />
            <Route path="/to-chuc" element={<ToChuc />} />
            <Route path="/phan-quyen" element={<PhanQuyen />} />
            <Route path="/nhat-ky" element={<NhatKy />} />
            <Route path="/cau-hinh" element={<CauHinhCongTy />} />
            <Route path="/thue" element={<ThueVung />} />
            <Route path="/nghi-phep" element={<NghiPhep />} />
            <Route path="/bang-luong" element={<BangLuong />} />
            <Route path="/lich-lam-viec" element={<LichLamViec />} />
            <Route path="/quy-trinh" element={<QuyTrinh />} />
            <Route path="/m/marketing/mang-xa-hoi" element={<MangXaHoi />} />
            <Route path="/m/:ma" element={<ModulePage />} />
            <Route path="/quy-trinh/:id" element={<ThietKeLuong />} />
            <Route path="/ket-noi" element={<KetNoiClaude />} />
            <Route path="/bao-cao-ngay" element={<BaoCaoNgay />} />
            <Route path="*" element={<Navigate to="/tong-quan" replace />} />
          </Route>
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
