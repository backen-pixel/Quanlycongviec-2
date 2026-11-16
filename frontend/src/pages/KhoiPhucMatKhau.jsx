import { useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, KeyRound, Loader2, LogOut, MailCheck, ShieldAlert } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { BaoLoi } from '../components/HuyHieu';
import { DoManhMatKhau } from './DangKyWorkspace';

function Khung({ children }) {
  return (
    <div className="flex min-h-full items-center justify-center bg-slate-50 px-4 py-12">
      <div className="the w-full max-w-md p-8">{children}</div>
    </div>
  );
}

export function QuenMatKhau() {
  const [email, setEmail] = useState('');
  const [daGui, setDaGui] = useState(false);
  const [dangGui, setDangGui] = useState(false);
  const [loi, setLoi] = useState('');
  async function gui(e) {
    e.preventDefault(); setDangGui(true); setLoi('');
    try { await api.post('/auth/quen-mat-khau', { email }); setDaGui(true); } catch (err) { setLoi(loiCua(err)); }
    setDangGui(false);
  }
  return (
    <Khung>
      <Link to="/dang-nhap" className="mb-6 inline-flex items-center gap-1.5 text-[13px] text-slate-500 hover:text-slate-800"><ArrowLeft className="size-4" aria-hidden /> Về trang đăng nhập</Link>
      {daGui ? (
        <div className="text-center">
          <MailCheck className="mx-auto mb-4 size-10 text-emerald-600" aria-hidden />
          <h1 className="mb-2 text-xl font-bold">Kiểm tra hộp thư</h1>
          <p className="text-slate-600">Nếu <b>{email}</b> có tài khoản, một liên kết đặt lại mật khẩu vừa được gửi tới. Liên kết dùng được một lần.</p>
        </div>
      ) : (
        <form onSubmit={gui}>
          <h1 className="mb-2 text-2xl font-bold tracking-[-0.02em]">Quên mật khẩu</h1>
          <p className="mb-6 text-slate-500">Nhập email doanh nghiệp, chúng tôi gửi liên kết đặt lại mật khẩu.</p>
          <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>
          <label className="mb-6 block"><span className="nhan-truong">Email</span>
            <input type="email" required value={email} onChange={(e) => setEmail(e.target.value)} className="o-nhap !h-11" /></label>
          <button disabled={dangGui} className="nut nut-chinh !h-11 w-full">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />} Gửi liên kết</button>
        </form>
      )}
    </Khung>
  );
}

/** Supabase chuyển về đây với #access_token=…&type=recovery. */
export function DatLaiMatKhau() {
  const token = useMemo(() => new URLSearchParams(window.location.hash.slice(1)).get('access_token'), []);
  const [mk, setMk] = useState('');
  const [mk2, setMk2] = useState('');
  const [xong, setXong] = useState(false);
  const [loi, setLoi] = useState('');
  async function gui(e) {
    e.preventDefault(); setLoi('');
    if (mk !== mk2) { setLoi('Hai mật khẩu không khớp'); return; }
    try { await api.post('/auth/dat-lai-mat-khau', { token, password: mk }); setXong(true); } catch (err) { setLoi(loiCua(err)); }
  }
  if (!token) return <Khung><BaoLoi>Liên kết không hợp lệ hoặc đã hết hạn.</BaoLoi><Link to="/quen-mat-khau" className="mt-4 inline-block font-semibold text-accent-600">Gửi lại liên kết</Link></Khung>;
  return (
    <Khung>
      {xong ? (
        <div className="text-center">
          <KeyRound className="mx-auto mb-4 size-10 text-emerald-600" aria-hidden />
          <h1 className="mb-2 text-xl font-bold">Đã đổi mật khẩu</h1>
          <Link to="/dang-nhap" className="nut nut-chinh mt-4">Đăng nhập</Link>
        </div>
      ) : (
        <form onSubmit={gui} className="space-y-4">
          <h1 className="text-2xl font-bold tracking-[-0.02em]">Đặt mật khẩu mới</h1>
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">Mật khẩu mới</span>
            <input type="password" required minLength={10} value={mk} onChange={(e) => setMk(e.target.value)} className="o-nhap !h-11" /></label>
          <DoManhMatKhau mk={mk} />
          <label className="block"><span className="nhan-truong">Nhập lại</span>
            <input type="password" required value={mk2} onChange={(e) => setMk2(e.target.value)} className="o-nhap !h-11" /></label>
          <button className="nut nut-chinh !h-11 w-full">Lưu mật khẩu</button>
        </form>
      )}
    </Khung>
  );
}

/** Tự đổi mật khẩu. Đang dùng mật khẩu tạm thì bị đưa thẳng vào đây (DB chặn mọi dữ liệu tới khi đổi xong). */
export function DoiMatKhau() {
  const { toi, taiToi, dangXuat } = useAuth();
  const dieuHuong = useNavigate();
  const batBuoc = !!toi?.phai_doi_mat_khau;
  const [f, setF] = useState({ mat_khau_cu: '', mat_khau_moi: '', nhap_lai: '' });
  const [loi, setLoi] = useState('');
  const [xong, setXong] = useState(false);
  const [dangGui, setDangGui] = useState(false);
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  async function gui(e) {
    e.preventDefault(); setLoi('');
    if (f.mat_khau_moi !== f.nhap_lai) { setLoi('Hai mật khẩu mới không khớp'); return; }
    setDangGui(true);
    try {
      await api.post('/auth/doi-mat-khau', { mat_khau_cu: f.mat_khau_cu, mat_khau_moi: f.mat_khau_moi });
      if (batBuoc) { await taiToi(); dieuHuong('/tong-quan', { replace: true }); return; }
      setXong(true); setF({ mat_khau_cu: '', mat_khau_moi: '', nhap_lai: '' });
    } catch (err) { setLoi(loiCua(err)); }
    setDangGui(false);
  }
  return (
    <Khung>
      {!batBuoc && <Link to="/tong-quan" className="mb-6 inline-flex items-center gap-1.5 text-[13px] text-slate-500 hover:text-slate-800"><ArrowLeft className="size-4" aria-hidden /> Về trang tổng quan</Link>}
      {batBuoc && (
        <div className="mb-6 flex gap-3 rounded-xl border border-amber-200 bg-amber-50 p-4 text-[13px] text-amber-900">
          <ShieldAlert className="size-5 shrink-0" aria-hidden />
          <span>Chào <b>{toi.nhan_vien.ho_ten}</b>, bạn đang dùng <b>mật khẩu tạm</b> do quản trị cấp. Hãy đặt mật khẩu của riêng bạn trước khi vào hệ thống.</span>
        </div>
      )}
      {xong ? (
        <div className="text-center">
          <KeyRound className="mx-auto mb-4 size-10 text-emerald-600" aria-hidden />
          <h1 className="mb-2 text-xl font-bold">Đã đổi mật khẩu</h1>
          <p className="text-slate-600">Lần đăng nhập sau dùng mật khẩu mới.</p>
        </div>
      ) : (
        <form onSubmit={gui} className="space-y-4">
          <h1 className="text-2xl font-bold tracking-[-0.02em]">Đổi mật khẩu</h1>
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">{batBuoc ? 'Mật khẩu tạm được cấp' : 'Mật khẩu hiện tại'}</span>
            <input type="password" required autoComplete="current-password" value={f.mat_khau_cu} onChange={doi('mat_khau_cu')} className="o-nhap !h-11" /></label>
          <label className="block"><span className="nhan-truong">Mật khẩu mới</span>
            <input type="password" required minLength={10} autoComplete="new-password" value={f.mat_khau_moi} onChange={doi('mat_khau_moi')} className="o-nhap !h-11" /></label>
          <DoManhMatKhau mk={f.mat_khau_moi} />
          <p className="text-xs text-slate-500">Tối thiểu 10 ký tự, có chữ hoa, chữ thường, chữ số và ký hiệu đặc biệt.</p>
          <label className="block"><span className="nhan-truong">Nhập lại mật khẩu mới</span>
            <input type="password" required autoComplete="new-password" value={f.nhap_lai} onChange={doi('nhap_lai')} className="o-nhap !h-11" /></label>
          <button disabled={dangGui} className="nut nut-nhan !h-11 w-full">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />} Lưu mật khẩu mới</button>
          {batBuoc && <button type="button" onClick={() => { dangXuat(); dieuHuong('/dang-nhap'); }} className="flex w-full items-center justify-center gap-1.5 text-[13px] text-slate-500 hover:text-slate-800"><LogOut className="size-4" aria-hidden />Đăng xuất</button>}
        </form>
      )}
    </Khung>
  );
}
