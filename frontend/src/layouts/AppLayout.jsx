import { useEffect, useRef, useState } from 'react';
import { Link, NavLink, Outlet, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import {
  Bell, BookUser, Building2, CalendarDays, CalendarOff, KeyRound, ChevronDown, CircleHelp, ClipboardList, History, LayoutGrid, LogIn, LogOut, Menu, Network,
  Ellipsis, Boxes, Factory, Handshake, Truck,
  Receipt, Search, Settings, ShieldCheck, Store, UserPlus, Users, Wallet, X,
  Workflow,
} from 'lucide-react';
import api from '../lib/api';
import { useAuth } from '../lib/auth';
import { useSucKhoe } from '../lib/useSucKhoe';
import { ChuCai } from '../components/HuyHieu';
import { chuCaiDau } from '../lib/dinhDang';
import { moTaNhatKy } from '../lib/nhatKy';
import { MAU, useModules } from '../lib/module';

// Biểu tượng module có sẵn; module tự tạo dùng Boxes.
const ICON_MODULE = { crm: Handshake, san_xuat: Factory, ldvc: Truck };

// Nhóm menu theo bản Stitch. Mục chưa có màn → "Sắp có", không bấm được (không dẫn tới trang giả).
const NHOM = [
  { ten: 'Trung tâm điều hành', muc: [{ to: '/tong-quan', nhan: 'App Hub & Tổng quan', icon: LayoutGrid }] },
  { ten: 'Quản trị nhân lực', muc: [
    { to: '/nhan-vien', nhan: 'Danh sách nhân viên', icon: Users, end: true },
    { to: '/nhan-vien/them', nhan: 'Thêm mới nhân sự', icon: UserPlus, quyen: 'nhan_vien.them' },
    { to: '/chuc-danh', nhan: 'Danh mục chức danh', icon: ClipboardList },
    { to: '/to-chuc', nhan: 'Sơ đồ tổ chức', icon: Network },
    { to: '/thue', nhan: 'Thuế, BH & Lương vùng', icon: Receipt },
  ] },
  { ten: 'Chấm công & Lương', muc: [
    { to: '/nghi-phep', nhan: 'Nghỉ phép', icon: CalendarOff },
    { to: '/bang-luong', nhan: 'Bảng lương & phiếu lương', icon: Wallet },
    { to: '/lich-lam-viec', nhan: 'Lịch làm việc & Ngày lễ', icon: CalendarDays },
    { nhan: 'Chấm công', icon: ClipboardList, sapCo: true },
  ] },
  { ten: 'Vận hành', muc: [{ to: '/quy-trinh', nhan: 'Quy trình liên module', icon: Workflow }] },
  { ten: 'Bảo mật & hệ thống', muc: [
    { to: '/phan-quyen', nhan: 'Phân quyền & Vai trò', icon: ShieldCheck },
    { to: '/nhat-ky', nhan: 'Nhật ký truy cập', icon: History, quyen: 'nhat_ky.xem' },
    { to: '/cau-hinh', nhan: 'Cấu hình công ty', icon: Settings },
  ] },
  { ten: 'Xác thực & tài khoản', muc: [
    { to: '/dang-ky', nhan: 'Đăng ký Workspace mới', icon: Store },
    { nhan: 'Đổi tài khoản', icon: LogIn, dangXuat: true },
  ] },
];

function useDong(mo, setMo) {
  const ref = useRef(null);
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (ref.current && !ref.current.contains(e.target)) setMo(false); };
    document.addEventListener('mousedown', f);
    return () => document.removeEventListener('mousedown', f);
  }, [mo, setMo]);
  return ref;
}

function ChonCongTy() {
  const { toi, congTy, chonCongTy } = useAuth();
  const nhom = {};
  for (const c of toi.cong_ty) (nhom[c.he_sinh_thai.ten] ||= []).push(c);
  return (
    <label className="relative hidden h-10 max-w-xs min-w-0 items-center gap-2 rounded-xl border border-accent-100 bg-accent-50 pl-3 pr-8 text-[13px] font-semibold text-navy-800 focus-within:ring-2 focus-within:ring-accent-600 lg:flex">
      <Building2 className="size-4 shrink-0 text-accent-600" aria-hidden />
      <span className="sr-only">Công ty đang làm việc</span>
      <select value={congTy?.id || ''} onChange={(e) => chonCongTy(e.target.value)} className="absolute inset-0 cursor-pointer opacity-0">
        {Object.entries(nhom).map(([hst, ds]) => (
          <optgroup key={hst} label={hst}>{ds.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</optgroup>
        ))}
      </select>
      <span className="truncate">{congTy?.ten}</span>
      <ChevronDown className="pointer-events-none absolute right-2.5 size-4 text-slate-500" aria-hidden />
    </label>
  );
}

function TrangThaiMay({ online, ms }) {
  if (online === null) return null;
  return (
    <span className={clsx('hidden items-center gap-1.5 rounded px-2.5 py-1 text-xs font-semibold xl:flex',
      online ? 'bg-[#ecfdf5] text-[#065f46]' : 'bg-[#fef2f2] text-[#991b1b]')}>
      <span className="size-1.5 rounded-full bg-current" aria-hidden />{online ? `Máy chủ hoạt động · ${ms}ms` : 'Mất kết nối máy chủ'}
    </span>
  );
}

function Chuong() {
  const { coQuyen } = useAuth();
  const [mo, setMo] = useState(false);
  const [ds, setDs] = useState(null);
  const ref = useDong(mo, setMo);
  const xem = coQuyen('nhat_ky.xem');
  useEffect(() => {
    if (mo && xem && !ds) api.get('/nhat-ky', { params: { trang: 1 } }).then((r) => setDs(r.data.du_lieu.slice(0, 6))).catch(() => setDs([]));
  }, [mo, xem, ds]);
  return (
    <div ref={ref} className="relative">
      <button onClick={() => setMo(!mo)} aria-label="Hoạt động gần đây" aria-expanded={mo} className="rounded p-2 text-slate-600 hover:bg-slate-100"><Bell className="size-5" /></button>
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-80 rounded-lg border border-slate-300 bg-white shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <div className="border-b border-slate-200 px-4 py-3 font-semibold">Hoạt động gần đây</div>
          {!xem && <p className="px-4 py-6 text-center text-[13px] text-slate-500">Chưa có thông báo</p>}
          {xem && !ds && <p className="px-4 py-6 text-center text-[13px] text-slate-500">Đang tải…</p>}
          {xem && ds?.length === 0 && <p className="px-4 py-6 text-center text-[13px] text-slate-500">Chưa có hoạt động</p>}
          <ul className="max-h-80 divide-y divide-slate-100 overflow-y-auto">
            {ds?.map((r) => (
              <li key={r.id} className="px-4 py-2.5 text-[13px]">
                <div className="font-medium">{moTaNhatKy(r)}</div>
                <div className="text-xs text-slate-500">{r.nguoi}{r.doi_tuong ? ` → ${r.doi_tuong}` : ''} · {new Date(r.luc).toLocaleString('vi-VN', { dateStyle: 'short', timeStyle: 'short' })}</div>
              </li>
            ))}
          </ul>
          {xem && <Link to="/nhat-ky" onClick={() => setMo(false)} className="block border-t border-slate-200 px-4 py-2.5 text-center text-[13px] font-semibold text-accent-600">Xem toàn bộ nhật ký</Link>}
        </div>
      )}
    </div>
  );
}

function TroGiup() {
  const [mo, setMo] = useState(false);
  const ref = useDong(mo, setMo);
  return (
    <div ref={ref} className="relative hidden sm:block">
      <button onClick={() => setMo(!mo)} aria-label="Trợ giúp" aria-expanded={mo} className="rounded p-2 text-slate-600 hover:bg-slate-100"><CircleHelp className="size-5" /></button>
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-64 rounded-lg border border-slate-300 bg-white p-4 text-[13px] shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <div className="mb-2 font-semibold">Phím tắt</div>
          <div className="flex justify-between"><span>Tìm nhân viên</span><kbd className="rounded border border-slate-300 px-1.5 font-mono text-xs">/</kbd></div>
          <p className="mt-3 text-slate-500">Cần cấp quyền hoặc tài khoản? Liên hệ quản trị hệ sinh thái của bạn.</p>
        </div>
      )}
    </div>
  );
}

function TaiKhoan() {
  const { toi, congTy, dangXuat, laQuanTriHst, tenVaiTro } = useAuth();
  const [mo, setMo] = useState(false);
  const ref = useDong(mo, setMo);
  const vaiTro = laQuanTriHst() ? 'Quản trị hệ sinh thái' : tenVaiTro(toi.vai_tro?.[congTy?.id]);
  return (
    <div ref={ref} className="relative">
      <button onClick={() => setMo(!mo)} aria-expanded={mo} className="flex items-center gap-2.5 rounded px-1.5 py-1 hover:bg-slate-100">
        <ChuCai chu={chuCaiDau(toi.nhan_vien.ho_ten)} />
        <span className="hidden text-left md:block">
          <span className="block text-[13px] font-semibold leading-4">{toi.nhan_vien.ho_ten}</span>
          <span className="block text-xs text-slate-500">{vaiTro}</span>
        </span>
        <ChevronDown className="size-4 text-slate-500" aria-hidden />
      </button>
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-60 rounded-lg border border-slate-300 bg-white p-1 shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <div className="truncate px-3 py-2 text-xs text-slate-500">{toi.nhan_vien.email}</div>
          <Link to={`/nhan-vien/${toi.nhan_vien.id}`} onClick={() => setMo(false)} className="flex items-center gap-2 rounded px-3 py-2 hover:bg-slate-50">
            <BookUser className="size-4" aria-hidden /> Hồ sơ của tôi
          </Link>
          <Link to="/doi-mat-khau" onClick={() => setMo(false)} className="flex items-center gap-2 rounded px-3 py-2 hover:bg-slate-50">
            <KeyRound className="size-4" aria-hidden /> Đổi mật khẩu
          </Link>
          <button onClick={dangXuat} className="flex w-full items-center gap-2 rounded px-3 py-2 text-left text-red-600 hover:bg-red-50">
            <LogOut className="size-4" aria-hidden /> Đăng xuất
          </button>
        </div>
      )}
    </div>
  );
}

function OTim() {
  const dieuHuong = useNavigate();
  const ref = useRef(null);
  useEffect(() => {
    const f = (e) => {
      if (e.key === '/' && !/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)) { e.preventDefault(); ref.current?.focus(); }
    };
    window.addEventListener('keydown', f);
    return () => window.removeEventListener('keydown', f);
  }, []);
  return (
    <form role="search" onSubmit={(e) => { e.preventDefault(); dieuHuong(`/nhan-vien?q=${encodeURIComponent(ref.current.value.trim())}`); }}
      className="relative hidden min-w-0 max-w-md flex-1 md:block">
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input ref={ref} type="search" placeholder="Tìm nhân viên theo tên, mã NV, email…" aria-label="Tìm nhân viên"
        className="h-10 w-full rounded-xl border border-transparent bg-slate-100/80 pl-9 pr-10 text-[13px] transition focus:border-cham-500 focus:bg-white focus:outline-none focus:ring-4 focus:ring-cham-500/15" />
      <kbd className="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 rounded border border-slate-300 bg-white px-1.5 font-mono text-[11px] text-slate-500">/</kbd>
    </form>
  );
}

function Logo({ toi }) {
  return (
    <Link to="/tong-quan" className="flex items-center gap-3">
      <span className="flex size-10 items-center justify-center rounded-xl bg-gradient-to-br from-accent-600 to-cham-500 text-white shadow-[0_8px_18px_-8px_rgba(99,102,241,.9)]"><LayoutGrid className="size-5" aria-hidden /></span>
      <span className="leading-4">
        <span className={clsx('block text-[17px] font-bold tracking-[-0.02em]', toi && 'text-white')}>QLCV2</span>
        <span className={clsx('block text-[10px] font-semibold uppercase tracking-[0.14em]', toi ? 'text-slate-400' : 'text-slate-500')}>Enterprise core</span>
      </span>
    </Link>
  );
}

// Nhóm menu đầy đủ: nhóm tĩnh + module nghiệp vụ mình có quyền xem (CRM, Sản xuất, LĐVC, module tự tạo).
function useNhomMenu() {
  const { coQuyen, congTy } = useAuth();
  const dsModule = (useModules(congTy?.id) || []).filter((m) => coQuyen(`${m.ma}.xem`));
  const nhom = dsModule.length ? [NHOM[0], { ten: 'Kinh doanh & vận hành', muc: dsModule.map((m) => ({ to: `/m/${m.ma}`, nhan: m.ten, icon: ICON_MODULE[m.ma] || Boxes, mau: m.mau || 'xanh' })) }, ...NHOM.slice(1)] : NHOM;
  return nhom.map((n) => ({ ...n, muc: n.muc.filter((m) => !m.quyen || coQuyen(m.quyen)) }));
}

function ThanhBen({ dong }) {
  const { coQuyen, dangXuat, congTy, toi, chonCongTy } = useAuth();
  const muc = 'flex items-center gap-3 rounded-lg px-3 py-2.5 text-[13.5px] font-medium transition-colors';
  const nhom = useNhomMenu();
  return (
    <nav className="flex h-full flex-col bg-gradient-to-b from-navy-900 to-navy-950 text-slate-300" aria-label="Menu chính">
      <div className="px-5 pb-2 pt-5"><Logo toi /></div>
      {dong && toi.cong_ty.length > 1 && (
        <label className="mx-3 mt-3 block lg:hidden"><span className="mb-1 block px-2 text-[10.5px] font-bold uppercase tracking-[0.12em] text-slate-500">Công ty đang làm việc</span>
          <select value={congTy?.id || ''} onChange={(e) => { chonCongTy(e.target.value); dong(); }}
            className="h-10 w-full rounded-lg border border-white/10 bg-white/5 px-3 text-[13px] font-semibold text-white">
            {toi.cong_ty.map((c) => <option key={c.id} value={c.id} className="text-slate-900">{c.ten}</option>)}</select></label>
      )}
      <div className="flex-1 space-y-6 overflow-y-auto px-3 py-5">
        {nhom.map((n) => (
          <div key={n.ten}>
            <div className="mb-2 px-3 text-[10.5px] font-bold uppercase tracking-[0.12em] text-slate-500">{n.ten}</div>
            <div className="flex flex-col gap-1">
              {n.muc.filter((m) => !m.quyen || coQuyen(m.quyen)).map((m) => {
                const Icon = m.icon;
                if (m.sapCo) return (
                  <span key={m.nhan} className={clsx(muc, 'cursor-not-allowed text-slate-500')} title="Phân hệ chưa có">
                    <Icon className="size-[18px] shrink-0" aria-hidden /><span className="truncate">{m.nhan}</span><span className="ml-auto shrink-0 rounded-full bg-white/10 px-2 py-0.5 text-[10px] font-semibold text-slate-400">Sắp có</span>
                  </span>
                );
                if (m.dangXuat) return (
                  <button key={m.nhan} onClick={dangXuat} className={clsx(muc, 'text-left hover:bg-white/5 hover:text-white')}>
                    <Icon className="size-[18px]" aria-hidden /> {m.nhan}
                  </button>
                );
                return (
                  <NavLink key={m.to} to={m.to} end={m.end} onClick={dong}
                    className={({ isActive }) => clsx(muc, isActive
                      ? 'bg-gradient-to-r from-accent-600 to-cham-500 text-white shadow-[0_8px_20px_-10px_rgba(99,102,241,.9)]'
                      : 'hover:bg-white/5 hover:text-white')}>
                    <Icon className="size-[18px]" aria-hidden /> {m.nhan}
                  </NavLink>
                );
              })}
            </div>
          </div>
        ))}
      </div>
      <div className="m-3 rounded-xl bg-white/5 p-3 text-xs ring-1 ring-white/10">
        <div className="flex items-center gap-1.5 font-semibold text-white"><span className="size-2 rounded-full bg-emerald-400 shadow-[0_0_0_3px_rgba(52,211,153,.2)]" aria-hidden />QLCV2 v0.5</div>
        <div className="mt-1 truncate text-slate-400">{congTy?.he_sinh_thai?.ten}</div>
      </div>
    </nav>
  );
}

// Màu ô biểu tượng theo nhóm (bảng "Thêm" trên điện thoại)
const TONG_NHOM = ['bg-indigo-50 text-indigo-600', 'bg-blue-50 text-blue-600', 'bg-sky-50 text-sky-600', 'bg-emerald-50 text-emerald-600',
  'bg-violet-50 text-violet-600', 'bg-slate-100 text-slate-600', 'bg-amber-50 text-amber-600'];

/** Điện thoại: bảng trượt từ dưới lên, lưới biểu tượng theo nhóm (thay menu trượt trái). Vuốt xuống ở phần đầu để đóng. */
function BangThem({ dong }) {
  const { toi, congTy, chonCongTy, dangXuat, laQuanTriHst, tenVaiTro } = useAuth();
  const nhom = useNhomMenu();
  const [hien, setHien] = useState(false);
  const [tim, setTim] = useState('');
  const [keo, setKeo] = useState(0);
  const y0 = useRef(null);
  useEffect(() => { const r = requestAnimationFrame(() => setHien(true)); return () => cancelAnimationFrame(r); }, []);
  const dongMuot = () => { setHien(false); setTimeout(dong, 200); };
  useEffect(() => { const f = (e) => e.key === 'Escape' && dong(); window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f); }, [dong]);
  const t = tim.trim().toLowerCase();
  const ds = nhom.map((n, i) => ({ ...n, tong: TONG_NHOM[i % TONG_NHOM.length], muc: n.muc.filter((m) => !m.dangXuat && (!t || m.nhan.toLowerCase().includes(t))) }))
    .filter((n) => n.muc.length);
  const vaiTro = laQuanTriHst() ? 'Quản trị hệ sinh thái' : tenVaiTro(toi.vai_tro?.[congTy?.id]);
  const keoDau = {
    onTouchStart: (e) => { y0.current = e.touches[0].clientY; },
    onTouchMove: (e) => { if (y0.current != null) setKeo(Math.max(0, e.touches[0].clientY - y0.current)); },
    onTouchEnd: () => { if (keo > 110) dongMuot(); setKeo(0); y0.current = null; },
  };
  const o = 'flex flex-col items-center gap-1.5 rounded-xl p-1 text-center';
  return (
    <div className="fixed inset-0 z-50 md:hidden">
      <div className={clsx('absolute inset-0 bg-navy-900/50 backdrop-blur-[2px] transition-opacity duration-200', hien ? 'opacity-100' : 'opacity-0')} onClick={dongMuot} />
      <div role="dialog" aria-modal="true" aria-label="Tất cả chức năng"
        style={{ transform: hien ? `translateY(${keo}px)` : 'translateY(100%)' }}
        className={clsx('absolute inset-x-0 bottom-0 flex max-h-[88vh] flex-col rounded-t-3xl bg-white shadow-2xl', !keo && 'transition-transform duration-200 ease-out')}>
        <div {...keoDau} className="shrink-0 cursor-grab px-5 pb-3 pt-2.5">
          <div className="mx-auto mb-3 h-1.5 w-10 rounded-full bg-slate-300" aria-hidden />
          <div className="flex items-center gap-3">
            <h2 className="flex-1 text-[17px] font-bold">Tất cả chức năng</h2>
            <button onClick={dongMuot} className="rounded-full bg-slate-100 p-1.5 text-slate-600" aria-label="Đóng"><X className="size-4" /></button>
          </div>
          <label className="relative mt-3 block">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm chức năng…" aria-label="Tìm chức năng"
              className="h-10 w-full rounded-xl bg-slate-100 pl-9 pr-3 text-[14px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/40" />
          </label>
          {toi.cong_ty.length > 1 && !t && (
            <div className="-mx-5 mt-3 flex gap-2 overflow-x-auto px-5" role="radiogroup" aria-label="Công ty đang làm việc">
              {toi.cong_ty.map((c) => (
                <button key={c.id} role="radio" aria-checked={c.id === congTy?.id} onClick={() => chonCongTy(c.id)}
                  className={clsx('flex shrink-0 items-center gap-1.5 rounded-full border px-3 py-1.5 text-[12.5px] font-semibold',
                    c.id === congTy?.id ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-600')}>
                  <Building2 className="size-3.5" aria-hidden />{c.ten}</button>))}
            </div>
          )}
        </div>

        <div className="flex-1 space-y-5 overflow-y-auto overscroll-contain px-4 pb-4">
          {ds.map((n) => (
            <section key={n.ten}>
              <h3 className="mb-2 px-1 text-[11px] font-bold uppercase tracking-[0.1em] text-slate-400">{n.ten}</h3>
              <div className="grid grid-cols-4 gap-x-1 gap-y-3">
                {n.muc.map((m) => {
                  const Icon = m.icon;
                  const oIcon = (cls) => (
                    <span className={clsx('relative flex size-12 items-center justify-center rounded-2xl', cls)}>
                      <Icon className="size-[22px]" aria-hidden />
                    </span>);
                  if (m.sapCo) return (
                    <span key={m.nhan} className={clsx(o, 'opacity-50')} title="Phân hệ chưa có">{oIcon('bg-slate-100 text-slate-400')}
                      <span className="text-[11px] font-medium leading-tight text-slate-500">{m.nhan}</span>
                      <span className="-mt-1 rounded-full bg-slate-100 px-1.5 text-[9.5px] font-semibold text-slate-500">Sắp có</span></span>);
                  return (
                    <NavLink key={m.to} to={m.to} end={m.end} onClick={dong} className={o}>
                      {({ isActive }) => <>
                        {oIcon(clsx(m.mau ? [MAU[m.mau].nen, MAU[m.mau].chu] : n.tong, isActive && 'ring-2 ring-accent-600 ring-offset-2'))}
                        <span className={clsx('line-clamp-2 text-[11px] font-medium leading-tight', isActive ? 'text-accent-700' : 'text-slate-700')}>{m.nhan}</span></>}
                    </NavLink>);
                })}
              </div>
            </section>
          ))}
          {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Không có chức năng phù hợp</p>}
        </div>

        <div className="shrink-0 border-t border-slate-100 px-4 pb-[calc(env(safe-area-inset-bottom)+12px)] pt-3">
          <div className="flex items-center gap-3">
            <ChuCai chu={chuCaiDau(toi.nhan_vien.ho_ten)} />
            <div className="min-w-0 flex-1"><div className="truncate text-[13.5px] font-semibold">{toi.nhan_vien.ho_ten}</div><div className="truncate text-[11.5px] text-slate-500">{vaiTro} · {congTy?.ten}</div></div>
          </div>
          <div className="mt-3 grid grid-cols-3 gap-2 text-[12px] font-semibold">
            <Link to={`/nhan-vien/${toi.nhan_vien.id}`} onClick={dong} className="flex flex-col items-center gap-1 rounded-xl bg-slate-50 py-2 text-slate-700"><BookUser className="size-4" aria-hidden />Hồ sơ</Link>
            <Link to="/doi-mat-khau" onClick={dong} className="flex flex-col items-center gap-1 rounded-xl bg-slate-50 py-2 text-slate-700"><KeyRound className="size-4" aria-hidden />Mật khẩu</Link>
            <button onClick={dangXuat} className="flex flex-col items-center gap-1 rounded-xl bg-rose-50 py-2 text-rose-600"><LogOut className="size-4" aria-hidden />Đăng xuất</button>
          </div>
        </div>
      </div>
    </div>
  );
}

// Thanh nút dưới đáy cho điện thoại (< md): 4 mục hay dùng + "Thêm" mở menu đầy đủ.
const DAY = [
  { to: '/tong-quan', nhan: 'Tổng quan', icon: LayoutGrid },
  { to: '/nhan-vien', nhan: 'Nhân viên', icon: Users },
  { to: '/nghi-phep', nhan: 'Nghỉ phép', icon: CalendarOff },
  { to: '/bang-luong', nhan: 'Lương', icon: Wallet },
];
function ThanhDay({ moMenu }) {
  const o = 'flex min-w-0 flex-1 flex-col items-center justify-center gap-0.5 text-[10.5px] font-semibold';
  return (
    <nav aria-label="Menu nhanh" className="flex h-16 shrink-0 border-t border-slate-200 bg-white/95 pb-[env(safe-area-inset-bottom)] backdrop-blur-md print:hidden md:hidden">
      {DAY.map(({ to, nhan, icon: Icon }) => (
        <NavLink key={to} to={to} className={({ isActive }) => clsx(o, isActive ? 'text-accent-600' : 'text-slate-500')}>
          {({ isActive }) => <>
            <span className={clsx('flex h-7 w-12 items-center justify-center rounded-full transition-colors', isActive && 'bg-accent-50')}><Icon className="size-5" aria-hidden /></span>
            <span className="truncate">{nhan}</span></>}
        </NavLink>
      ))}
      <button onClick={moMenu} className={clsx(o, 'text-slate-500')} aria-label="Tất cả chức năng" aria-haspopup="dialog">
        <span className="flex h-7 w-12 items-center justify-center"><Ellipsis className="size-5" aria-hidden /></span><span>Thêm</span>
      </button>
    </nav>
  );
}

export default function AppLayout() {
  const [moMenu, setMoMenu] = useState(false);
  const [moThem, setMoThem] = useState(false);
  const { congTy } = useAuth();
  const { online, ms } = useSucKhoe();
  useEffect(() => {
    if (!moMenu) return undefined;
    const f = (e) => { if (e.key === 'Escape') setMoMenu(false); };
    window.addEventListener('keydown', f);
    return () => window.removeEventListener('keydown', f);
  }, [moMenu]);
  return (
    <div className="flex h-full">
      <aside className="hidden w-[264px] shrink-0 print:!hidden lg:block"><ThanhBen /></aside>
      {moMenu && (
        <div className="fixed inset-0 z-40 lg:hidden">
          <div className="absolute inset-0 bg-navy-900/50 backdrop-blur-[4px]" onClick={() => setMoMenu(false)} />
          <aside className="absolute inset-y-0 left-0 w-72 shadow-2xl">
            <button onClick={() => setMoMenu(false)} className="absolute right-3 top-5 z-10 rounded-lg p-1.5 text-slate-400 hover:bg-white/10" aria-label="Đóng menu"><X className="size-5" /></button>
            <ThanhBen dong={() => setMoMenu(false)} />
          </aside>
        </div>
      )}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="z-20 flex h-16 shrink-0 items-center gap-3 border-b border-slate-200/70 bg-white/80 px-4 backdrop-blur-md print:hidden lg:px-8">
          <button onClick={() => setMoMenu(true)} className="hidden rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 md:block lg:hidden" aria-label="Mở menu"><Menu className="size-5" /></button>
          <span className="lg:hidden"><Logo /></span>
          <OTim />
          <ChonCongTy />
          <div className="ml-auto flex items-center gap-1">
            <TrangThaiMay online={online} ms={ms} /><Chuong /><TroGiup />
            <span className="mx-1 hidden h-8 w-px bg-slate-200 sm:block" aria-hidden />
            <TaiKhoan />
          </div>
        </header>
        <div className="flex min-w-0 flex-1 flex-col overflow-y-auto">
          <main className="flex-1"><Outlet /></main>
          <footer className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-200/70 px-4 py-3 text-xs text-slate-500 print:hidden md:px-8">
            <span>© {new Date().getFullYear()} QLCV2 · {congTy?.he_sinh_thai?.ten}</span>
            {online !== null && (
              <span className={clsx('flex items-center gap-1.5 font-semibold', online ? 'text-emerald-700' : 'text-rose-700')}>
                <span className="size-1.5 rounded-full bg-current" aria-hidden />{online ? `Máy chủ hoạt động · Phản hồi ${ms}ms` : 'Mất kết nối máy chủ'}
              </span>
            )}
          </footer>
        </div>
        <ThanhDay moMenu={() => setMoThem(true)} />
        {moThem && <BangThem dong={() => setMoThem(false)} />}
      </div>
    </div>
  );
}
