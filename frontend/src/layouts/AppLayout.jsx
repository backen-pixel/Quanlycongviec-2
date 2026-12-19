import { Suspense, useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { Link, NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import ChuongThongBao from '../components/ChuongThongBao';
import clsx from 'clsx';
import {
  BookUser, Building2, Loader2, Check, ChevronDown, ChevronsUpDown, CircleHelp, KeyRound, LayoutGrid, LogOut, Menu, PanelLeftClose, PanelLeftOpen, PlugZap, Search, X,
} from 'lucide-react';
import api from '../lib/api';
import { useAuth } from '../lib/auth';
import { useSucKhoe } from '../lib/useSucKhoe';
import { ChuCai } from '../components/HuyHieu';
import { chuCaiDau } from '../lib/dinhDang';
import { MAU, useModulesNhieu } from '../lib/module';
import { cheHienTai, SAP_CO, usePhanHe } from '../lib/phanHe';
import { mucThanhDay } from '../lib/manXuong';
import { ChatProvider } from '../lib/chat';
import BongBongChat from '../components/chat/BongBongChat';
import HuongDanTrang from '../components/HuongDanTrang';

/** Menu thả của thanh đầu: bấm ra ngoài hoặc Esc thì đóng (docs/05 mục 13). */
function useDong(mo, setMo) {
  const ref = useRef(null);
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (ref.current && !ref.current.contains(e.target)) setMo(false); };
    const esc = (e) => { if (e.key === 'Escape') setMo(false); };
    document.addEventListener('mousedown', f); document.addEventListener('keydown', esc);
    return () => { document.removeEventListener('mousedown', f); document.removeEventListener('keydown', esc); };
  }, [mo, setMo]);
  return ref;
}

/** Công ty được chọn: ở trang module chỉ những công ty có module đó (theo khối, cong_ty_module); chưa tải xong thì tạm giữ.
 *  Công ty đang chọn luôn có mặt để ô chọn không mất giá trị. */
export function useCongTyChon() {
  const { toi, congTy } = useAuth();
  const ma = useLocation().pathname.match(/^\/modules\/([^/]+)/)?.[1];
  const dsMod = useModulesNhieu(ma ? toi.cong_ty.map((c) => c.id) : []);
  if (!ma) return toi.cong_ty;
  return toi.cong_ty.filter((c) => c.id === congTy?.id || !dsMod[c.id] || dsMod[c.id].some((m) => m.ma === ma));
}

function ChonCongTy() {
  const { congTy, chonCongTy } = useAuth();
  const nhom = {};
  for (const c of useCongTyChon()) (nhom[c.he_sinh_thai.ten] ||= []).push(c);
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

function TroGiup() {
  const vt = useLocation();
  const laModule = vt.pathname.startsWith('/modules/');   // trang phân hệ: phím "/" vào ô tìm thẻ
  const moThe = /[?&]record=/.test(vt.search);   // ngăn chi tiết thẻ (z-40) phủ cả nút Trợ giúp ở đầu trang
  const [mo, setMo] = useState(false);
  const [huongDan, setHuongDan] = useState(false);   // ngăn hướng dẫn: false | 'trang' | 'so_tay'
  const ref = useDong(mo, setMo);
  return (
    <div ref={ref} className="relative">
      <button onClick={() => setMo(!mo)} aria-label="Trợ giúp" aria-expanded={mo} className="cham-rong relative rounded p-2 text-slate-600 hover:bg-slate-100"><CircleHelp className="size-5" /></button>
      {huongDan && <HuongDanTrang soTay={huongDan === 'so_tay'} dong={() => setHuongDan(false)} />}
      {moThe && !huongDan && createPortal(
        <button type="button" onClick={() => setHuongDan('trang')} aria-label="Hướng dẫn trang này" title="Hướng dẫn trang này"
          // nút nổi đè nội dung thẻ (nút Thêm / Đính kèm của Bình luận, ô Giá trị): điện thoại ẩn (đóng thẻ rồi dùng nút ? ở đầu trang),
          // máy tính chỉ còn biểu tượng tròn cho bớt che
          className="fixed bottom-4 left-4 z-[45] flex size-10 items-center justify-center rounded-full bg-white text-accent-700 shadow-lg ring-1 ring-slate-300 hover:bg-slate-50 max-md:hidden">
          <CircleHelp className="size-5" aria-hidden /></button>, document.body)}
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-64 rounded-lg border border-slate-300 bg-white p-4 text-[13px] shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <button type="button" onClick={() => { setMo(false); setHuongDan('trang'); }} data-huong-dan="mo-huong-dan-trang"
            className="nut nut-chinh mb-2 w-full !h-9 text-[13px]">Hướng dẫn trang này</button>
          <button type="button" onClick={() => { setMo(false); setHuongDan('so_tay'); }} data-huong-dan="mo-so-tay-huong-dan"
            className="nut nut-phu mb-3 w-full !h-9 text-[13px]">Sổ tay hướng dẫn sử dụng</button>
          <div className="mb-2 font-semibold">Phím tắt</div>
          <div className="flex justify-between"><span>{laModule ? 'Tìm thẻ' : 'Tìm nhân viên'}</span><kbd className="rounded border border-slate-300 px-1.5 font-mono text-xs">/</kbd></div>
          <p className="mt-3 text-slate-500">Cần cấp quyền hoặc tài khoản? Liên hệ quản trị hệ sinh thái của bạn.</p>
        </div>
      )}
    </div>
  );
}

function TaiKhoan() {
  const { toi, congTy, chonCongTy, dangXuat, laQuanTriHst, tenVaiTro } = useAuth();
  const dsCongTy = useCongTyChon();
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
        <div className="absolute right-0 top-full z-30 mt-1 w-64 rounded-lg border border-slate-300 bg-white p-1 shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <div className="truncate px-3 py-2 text-xs text-slate-500">{toi.nhan_vien.email}</div>
          {dsCongTy.length > 1 && (
            <label className="block px-3 pb-2"><span className="mb-1 flex items-center gap-1.5 text-xs font-semibold text-slate-500"><Building2 className="size-3.5" aria-hidden />Công ty đang làm việc</span>
              <select value={congTy?.id || ''} onChange={(e) => { chonCongTy(e.target.value); setMo(false); }} className="o-nhap !h-9 text-[13px]">
                {dsCongTy.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>)}
          <Link to={`/employees/${toi.nhan_vien.id}`} onClick={() => setMo(false)} className="flex items-center gap-2 rounded px-3 py-2 hover:bg-slate-50">
            <BookUser className="size-4" aria-hidden /> Hồ sơ của tôi
          </Link>
          <Link to="/change-password" onClick={() => setMo(false)} className="flex items-center gap-2 rounded px-3 py-2 hover:bg-slate-50">
            <KeyRound className="size-4" aria-hidden /> Đổi mật khẩu
          </Link>
          <Link to="/integrations/claude" onClick={() => setMo(false)} className="flex items-center gap-2 rounded px-3 py-2 hover:bg-slate-50">
            <PlugZap className="size-4" aria-hidden /> Kết nối Claude
          </Link>
          <button onClick={dangXuat} className="flex w-full items-center gap-2 rounded px-3 py-2 text-left text-red-600 hover:bg-red-50">
            <LogOut className="size-4" aria-hidden /> Đăng xuất
          </button>
        </div>
      )}
    </div>
  );
}

const TEN_NHOM = { lead: 'Lead', deal: 'Deal', khach: 'Khách' };
const MAU_NHOM = { lead: 'bg-accent-50 text-accent-700', deal: 'bg-amber-50 text-amber-700', khach: 'bg-emerald-50 text-emerald-700' };

/** Trang module (CRM…): ô tìm lead / deal theo tên, SĐT, #số trên mọi công ty xem được. Chọn thẻ ở công ty khác thì đổi công ty rồi mở thẻ. */
function OTimThe({ ma }) {
  const loai = ma === 'crm' ? 'lead / deal' : 'thẻ';   // chữ theo vai: màn xưởng / đội lắp không nói lead / deal
  const { congTy } = useAuth();
  const dieuHuong = useNavigate();
  const ref = useRef(null);
  const [q, setQ] = useState('');
  const [ds, setDs] = useState(null);   // null = chưa tìm
  const [dang, setDang] = useState(false);
  const [chon, setChon] = useState(0);
  const [mo, setMo] = useState(false);
  const vung = useDong(mo, setMo);
  useEffect(() => {
    const f = (e) => {
      if (e.key === '/' && !/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)) { e.preventDefault(); ref.current?.focus(); }
    };
    window.addEventListener('keydown', f);
    return () => window.removeEventListener('keydown', f);
  }, []);
  useEffect(() => {
    const t = q.trim();
    if (t.length < 2 && !/^#?\d+$/.test(t)) { setDs(null); return undefined; }
    let bo = false;
    setDang(true);
    const h = setTimeout(() => api.get('/ban-ghi/tim', { params: { module: ma, q: t } })
      .then((r) => { if (!bo) { setDs(r.data); setChon(0); } }).catch(() => { if (!bo) setDs([]); }).finally(() => { if (!bo) setDang(false); }), 250);
    return () => { bo = true; clearTimeout(h); };
  }, [q, ma]);
  const nhieuCongTy = new Set((ds || []).map((x) => x.cong_ty_id)).size > 1 || (ds || []).some((x) => x.cong_ty_id !== congTy?.id);
  const moThe = (x) => {   // ?company= : ModulePage tự đổi công ty đang chọn trước khi mở thẻ
    setMo(false); setQ('');
    dieuHuong(`/modules/${ma}?record=${x.id}${x.cong_ty_id !== congTy?.id ? `&company=${x.cong_ty_id}` : ''}`);
  };
  return (
    <div ref={vung} role="search" className="relative hidden min-w-0 max-w-xl flex-1 md:block">
      {dang ? <Loader2 className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 animate-spin text-slate-400" aria-hidden />
        : <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />}
      <input ref={ref} type="search" value={q} placeholder={`Tìm ${loai} theo tên, SĐT, #số…`} aria-label={`Tìm ${loai}`}
        role="combobox" aria-expanded={mo && ds !== null} aria-controls="kq-tim-the" autoComplete="off"
        onChange={(e) => { setQ(e.target.value); setMo(true); }} onFocus={() => setMo(true)}
        onKeyDown={(e) => {
          if (e.key === 'Escape') { setMo(false); return; }
          if (!ds?.length) return;
          if (e.key === 'ArrowDown') { e.preventDefault(); setChon((i) => Math.min(i + 1, ds.length - 1)); }
          if (e.key === 'ArrowUp') { e.preventDefault(); setChon((i) => Math.max(i - 1, 0)); }
          if (e.key === 'Enter') { e.preventDefault(); moThe(ds[chon]); }
        }}
        className="h-10 w-full rounded-xl border border-transparent bg-slate-100/80 pl-9 pr-10 text-[13px] transition focus:border-cham-500 focus:bg-white focus:outline-none focus:ring-4 focus:ring-cham-500/15" />
      <kbd className="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 rounded border border-slate-300 bg-white px-1.5 font-mono text-[11px] text-slate-500">/</kbd>
      {mo && ds !== null && (
        <ul id="kq-tim-the" role="listbox" aria-label={`Kết quả tìm ${loai}`}
          className="absolute inset-x-0 top-full z-30 mt-1.5 max-h-[70vh] overflow-y-auto rounded-xl border border-slate-200 bg-white p-1 shadow-[0_12px_30px_-12px_rgba(15,23,42,.25)]">
          {!ds.length ? <li className="px-3 py-6 text-center text-[13px] text-slate-500">Không thấy {loai} nào khớp "{q.trim()}".</li>
            : ds.map((x, i) => (
              <li key={x.id} role="option" aria-selected={i === chon}>
                <button type="button" onMouseEnter={() => setChon(i)} onClick={() => moThe(x)}
                  className={clsx('flex w-full items-center gap-2.5 rounded-lg px-3 py-2 text-left', i === chon && 'bg-slate-100')}>
                  <span className="so w-12 shrink-0 text-xs text-slate-400">#{x.so}</span>
                  <span className="min-w-0 flex-1">
                    <span className={clsx('block truncate text-[13px] font-semibold', x.ket_thuc_luc && 'text-slate-500')}>{x.tieu_de}</span>
                    <span className="block truncate text-xs text-slate-500">{x.buoc}{nhieuCongTy && x.cong_ty ? ` · ${x.cong_ty}` : ''}</span>
                  </span>
                  {x.nhom && <span className={clsx('shrink-0 rounded-md px-1.5 py-0.5 text-[11px] font-semibold', MAU_NHOM[x.nhom])}>{TEN_NHOM[x.nhom]}</span>}
                </button>
              </li>))}
        </ul>)}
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
    <form role="search" onSubmit={(e) => { e.preventDefault(); dieuHuong(`/employees?q=${encodeURIComponent(ref.current.value.trim())}`); }}
      className="relative hidden min-w-0 max-w-md flex-1 md:block">
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input ref={ref} type="search" placeholder="Tìm nhân viên theo tên, mã NV, email…" aria-label="Tìm nhân viên"
        className="h-10 w-full rounded-xl border border-transparent bg-slate-100/80 pl-9 pr-10 text-[13px] transition focus:border-cham-500 focus:bg-white focus:outline-none focus:ring-4 focus:ring-cham-500/15" />
      <kbd className="pointer-events-none absolute right-2.5 top-1/2 -translate-y-1/2 rounded border border-slate-300 bg-white px-1.5 font-mono text-[11px] text-slate-500">/</kbd>
    </form>
  );
}

function Logo({ toi, gon }) {
  return (
    <Link to="/dashboard" className="flex items-center gap-3" aria-label={gon ? 'QLCV2 — trang chủ' : undefined}>
      <span className="flex size-10 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-accent-600 to-cham-500 text-white shadow-[0_8px_18px_-8px_rgba(99,102,241,.9)]"><LayoutGrid className="size-5" aria-hidden /></span>
      <span className={clsx('leading-4', gon && 'sr-only')}>
        <span className={clsx('block text-[17px] font-bold tracking-[-0.02em]', toi && 'text-white')}>QLCV2</span>
        <span className={clsx('block text-[10px] font-semibold uppercase tracking-[0.14em]', toi ? 'text-slate-400' : 'text-slate-500')}>Enterprise core</span>
      </span>
    </Link>
  );
}

// Mục menu đang chọn: mục "kiểu xem" của module so theo ?view=, còn lại theo đường dẫn.
function useDangChon() {
  const loc = useLocation();
  return (m, isActive) => (m.che ? loc.pathname === m.to.split('?')[0] && cheHienTai(m.to.split('/')[2].split('?')[0], loc.search) === m.che : isActive);
}

/** Ô biểu tượng màu của một phân hệ. */
function IconPhanHe({ ph, co = 'size-8' }) {
  const Icon = ph?.icon || LayoutGrid;
  return <span className={clsx('flex shrink-0 items-center justify-center rounded-lg text-white', co, ph ? (MAU[ph.mau] || MAU.xanh).cham : 'bg-gradient-to-br from-accent-600 to-cham-500')}><Icon className="size-[18px]" aria-hidden /></span>;
}

/** Nút chuyển phân hệ ở đầu thanh bên. */
function ChuyenPhanHe({ ds, hienTai, dong, gon }) {
  const [mo, setMo] = useState(false);
  const ref = useDong(mo, setMo);
  const muc = 'flex items-center gap-3 rounded-lg px-2.5 py-2 text-[13px] font-medium text-slate-300 hover:bg-white/5 hover:text-white';
  return (
    <div ref={ref} className="relative mx-3 mt-4">
      <button onClick={() => setMo(!mo)} aria-expanded={mo} aria-haspopup="menu" title={gon ? `Phân hệ: ${hienTai?.ten || 'Trang chủ'}` : undefined}
        className={clsx('flex w-full items-center gap-3 rounded-xl bg-white/5 py-2.5 text-left ring-1 ring-white/10 transition hover:bg-white/10', gon ? 'justify-center px-0' : 'px-3')}>
        <IconPhanHe ph={hienTai} />
        <span className={clsx('min-w-0 flex-1', gon && 'sr-only')}><span className="block text-[10px] font-bold uppercase tracking-[0.12em] text-slate-500">Phân hệ</span>
          <span className="block truncate text-[14px] font-semibold text-white">{hienTai?.ten || 'Trang chủ'}</span></span>
        {!gon && <ChevronsUpDown className="size-4 text-slate-400" aria-hidden />}
      </button>
      {mo && (
        <div role="menu" className={clsx('absolute top-full z-30 mt-1.5 space-y-0.5 rounded-xl bg-navy-950 p-1.5 shadow-2xl ring-1 ring-white/10', gon ? 'left-0 w-64' : 'inset-x-0')}>
          <Link role="menuitem" to="/dashboard" onClick={() => { setMo(false); dong?.(); }} className={muc}><IconPhanHe co="size-7" />Trang chủ · App Hub</Link>
          {ds.map((ph) => (
            <Link role="menuitem" key={ph.ma} to={ph.vao} onClick={() => { setMo(false); dong?.(); }} className={clsx(muc, ph.ma === hienTai?.ma && 'bg-white/10 text-white')}>
              <IconPhanHe ph={ph} co="size-7" /><span className="min-w-0 flex-1 truncate">{ph.ten}</span>{ph.ma === hienTai?.ma && <Check className="size-4" aria-hidden />}
            </Link>))}
        </div>
      )}
    </div>
  );
}

/** Menu trái. gon = thu gọn (chỉ biểu tượng, tên hiện khi rê chuột); doiGon có thì hiện nút Ẩn / Hiện menu (máy tính). */
function ThanhBen({ dong, gon, doiGon }) {
  const { dangXuat, congTy, toi } = useAuth();
  const { ds, hienTai } = usePhanHe();
  const dangChon = useDangChon();
  const muc = clsx('flex items-center gap-3 rounded-lg py-2.5 text-[13.5px] font-medium transition-colors', gon ? 'justify-center px-0' : 'px-3');
  const sang = 'bg-gradient-to-r from-accent-600 to-cham-500 text-white shadow-[0_8px_20px_-10px_rgba(99,102,241,.9)]';
  const ve = (m) => {
    const Icon = m.icon;
    if (m.sapCo) return (
      <span key={m.nhan} className={clsx(muc, 'cursor-not-allowed text-slate-500')} title={gon ? `${m.nhan} — chưa có` : 'Chức năng chưa có'}>
        <Icon className="size-[18px] shrink-0" aria-hidden /><span className={clsx('truncate', gon && 'sr-only')}>{m.nhan}</span>{!gon && <span className="ml-auto shrink-0 rounded-full bg-white/10 px-2 py-0.5 text-[10px] font-semibold text-slate-400">Sắp có</span>}
      </span>);
    if (m.dangXuat) return (
      <button key={m.nhan} onClick={dangXuat} title={gon ? m.nhan : undefined} className={clsx(muc, 'text-left hover:bg-white/5 hover:text-white')}><Icon className="size-[18px] shrink-0" aria-hidden /><span className={clsx(gon && 'sr-only')}>{m.nhan}</span></button>);
    return (
      <NavLink key={m.to} to={m.to} end={m.end} onClick={dong} title={gon ? m.nhan : undefined} className={({ isActive }) => clsx(muc, dangChon(m, isActive) ? sang : 'hover:bg-white/5 hover:text-white')}>
        <Icon className="size-[18px] shrink-0" aria-hidden /><span className={clsx('truncate', gon && 'sr-only')}>{m.nhan}</span>
      </NavLink>);
  };
  return (
    <nav className="flex h-full flex-col bg-gradient-to-b from-navy-900 to-navy-950 text-slate-300" aria-label="Menu chính">
      <div className={clsx('flex items-center gap-2 pb-1 pt-5', gon ? 'flex-col px-3' : 'px-5')}>
        <div className="min-w-0 flex-1"><Logo toi gon={gon} /></div>
        {doiGon && (
          <button onClick={doiGon} className="rounded-lg p-2 text-slate-400 transition hover:bg-white/10 hover:text-white"
            aria-label={gon ? 'Hiện menu' : 'Ẩn menu'} title={gon ? 'Hiện menu đầy đủ' : 'Ẩn menu (chỉ giữ biểu tượng)'}>
            {gon ? <PanelLeftOpen className="size-5" aria-hidden /> : <PanelLeftClose className="size-5" aria-hidden />}</button>)}
      </div>
      <ChuyenPhanHe ds={ds} hienTai={hienTai} dong={dong} gon={gon} />
      <div className={clsx('thanh-cuon-toi flex-1 overflow-y-auto overscroll-contain py-5', gon ? 'space-y-4 px-2' : 'space-y-6 px-3')}>
        {hienTai ? hienTai.nhom.map((n) => (
          <div key={n.ten}>
            {gon ? <div className="mx-3 mb-2 border-t border-white/10" role="separator" aria-label={n.ten} />
              : <div className="mb-2 px-3 text-[10.5px] font-bold uppercase tracking-[0.12em] text-slate-500">{n.ten}</div>}
            <div className="flex flex-col gap-1">{n.muc.map(ve)}</div>
          </div>
        )) : (
          <div>
            <div className="flex flex-col gap-1">{ve({ to: '/dashboard', nhan: 'App Hub & Tổng quan', icon: LayoutGrid, end: true })}</div>
            {gon ? <div className="mx-3 my-4 border-t border-white/10" role="separator" aria-label="Phân hệ" />
              : <div className="mb-2 mt-6 px-3 text-[10.5px] font-bold uppercase tracking-[0.12em] text-slate-500">Phân hệ</div>}
            <div className="flex flex-col gap-1">
              {ds.map((ph) => (
                <Link key={ph.ma} to={ph.vao} onClick={dong} title={gon ? ph.ten : undefined} className={clsx(muc, 'hover:bg-white/5 hover:text-white')}>
                  <IconPhanHe ph={ph} co="size-6" /><span className={clsx('min-w-0 flex-1 truncate', gon && 'sr-only')}>{ph.ten}</span>
                </Link>))}
              {SAP_CO.map((p) => ve({ nhan: p.ten, icon: p.icon, sapCo: true }))}
            </div>
          </div>
        )}
      </div>
      {gon ? <div className="m-3 flex justify-center py-2" title={`QLCV2 v0.5 · ${congTy?.he_sinh_thai?.ten || ''}`}><span className="size-2 rounded-full bg-emerald-400 shadow-[0_0_0_3px_rgba(52,211,153,.2)]" aria-hidden /></div> : (
      <div className="m-3 rounded-xl bg-white/5 p-3 text-xs ring-1 ring-white/10">
        <div className="flex items-center gap-1.5 font-semibold text-white"><span className="size-2 rounded-full bg-emerald-400 shadow-[0_0_0_3px_rgba(52,211,153,.2)]" aria-hidden />QLCV2 v0.5</div>
        <div className="mt-1 truncate text-slate-400">{congTy?.he_sinh_thai?.ten}</div>
      </div>)}
    </nav>
  );
}

// Màu ô biểu tượng theo nhóm (bảng "Thêm" trên điện thoại)
const TONG_NHOM = ['bg-blue-50 text-blue-600', 'bg-emerald-50 text-emerald-600', 'bg-amber-50 text-amber-600', 'bg-violet-50 text-violet-600', 'bg-sky-50 text-sky-600'];

/** Điện thoại: bảng trượt từ dưới lên — chức năng của phân hệ đang mở + chuyển phân hệ. Vuốt xuống ở phần đầu để đóng. */
function BangThem({ dong }) {
  const { toi, congTy, chonCongTy, dangXuat, laQuanTriHst, tenVaiTro } = useAuth();
  const dsCongTy = useCongTyChon();
  const { ds: dsPh, hienTai } = usePhanHe();
  const dangChon = useDangChon();
  const [hien, setHien] = useState(false);
  const [tim, setTim] = useState('');
  const [keo, setKeo] = useState(0);
  const y0 = useRef(null);
  useEffect(() => { const r = requestAnimationFrame(() => setHien(true)); return () => cancelAnimationFrame(r); }, []);
  const dongMuot = () => { setHien(false); setTimeout(dong, 200); };
  useEffect(() => { const f = (e) => e.key === 'Escape' && dong(); window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f); }, [dong]);
  const t = tim.trim().toLowerCase();
  const khop = (s) => !t || s.toLowerCase().includes(t);
  // đang tìm: tìm trong mọi phân hệ; không tìm: chỉ phân hệ đang mở
  const nguon = t ? dsPh : hienTai ? [hienTai] : [];
  const ds = nguon.flatMap((ph) => ph.nhom.map((n, i) => ({ ten: t ? `${ph.ten} · ${n.ten}` : n.ten, tong: TONG_NHOM[i % TONG_NHOM.length],
    muc: n.muc.filter((m) => !m.dangXuat && khop(m.nhan)) }))).filter((n) => n.muc.length);
  const phLoc = dsPh.filter((ph) => khop(ph.ten));
  const vaiTro = laQuanTriHst() ? 'Quản trị hệ sinh thái' : tenVaiTro(toi.vai_tro?.[congTy?.id]);
  const keoDau = {
    onTouchStart: (e) => { y0.current = e.touches[0].clientY; },
    onTouchMove: (e) => { if (y0.current != null) setKeo(Math.max(0, e.touches[0].clientY - y0.current)); },
    onTouchEnd: () => { if (keo > 110) dongMuot(); setKeo(0); y0.current = null; },
  };
  const o = 'flex flex-col items-center gap-1.5 rounded-xl p-1 text-center';
  const oIcon = (Icon, cls) => <span className={clsx('relative flex size-12 items-center justify-center rounded-2xl', cls)}><Icon className="size-[22px]" aria-hidden /></span>;
  return (
    <div className="fixed inset-0 z-50 md:hidden">
      <div className={clsx('absolute inset-0 bg-navy-900/50 backdrop-blur-[2px] transition-opacity duration-200', hien ? 'opacity-100' : 'opacity-0')} onClick={dongMuot} />
      <div role="dialog" aria-modal="true" aria-label="Tất cả chức năng"
        style={{ transform: hien ? `translateY(${keo}px)` : 'translateY(100%)' }}
        className={clsx('absolute inset-x-0 bottom-0 flex max-h-[88vh] flex-col rounded-t-3xl bg-white shadow-2xl', !keo && 'transition-transform duration-200 ease-out')}>
        <div {...keoDau} className="shrink-0 cursor-grab px-5 pb-3 pt-2.5">
          <div className="mx-auto mb-3 h-1.5 w-10 rounded-full bg-slate-300" aria-hidden />
          <div className="flex items-center gap-3">
            {hienTai && <IconPhanHe ph={hienTai} />}
            <h2 className="flex-1 text-[17px] font-bold">{hienTai ? hienTai.ten : 'Tất cả phân hệ'}</h2>
            <button onClick={dongMuot} className="cham-rong relative rounded-full bg-slate-100 p-1.5 text-slate-600" aria-label="Đóng"><X className="size-4" /></button>
          </div>
          <label className="relative mt-3 block">
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input type="search" value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm chức năng trong mọi phân hệ…" aria-label="Tìm chức năng"
              className="h-10 w-full rounded-xl bg-slate-100 pl-9 pr-3 text-[14px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/40" />
          </label>
          {dsCongTy.length > 1 && !t && (
            <div className="-mx-5 mt-3 flex gap-2 overflow-x-auto px-5" role="radiogroup" aria-label="Công ty đang làm việc">
              {dsCongTy.map((c) => (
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
                  if (m.sapCo) return (
                    <span key={m.nhan} className={clsx(o, 'opacity-50')} title="Chức năng chưa có">{oIcon(m.icon, 'bg-slate-100 text-slate-400')}
                      <span className="text-[11px] font-medium leading-tight text-slate-500">{m.nhan}</span>
                      <span className="-mt-1 rounded-full bg-slate-100 px-1.5 text-[9.5px] font-semibold text-slate-500">Sắp có</span></span>);
                  return (
                    <NavLink key={m.to} to={m.to} end={m.end} onClick={dong} className={o}>
                      {({ isActive }) => <>
                        {oIcon(m.icon, clsx(n.tong, dangChon(m, isActive) && 'ring-2 ring-accent-600 ring-offset-2'))}
                        <span className={clsx('line-clamp-2 text-[11px] font-medium leading-tight', dangChon(m, isActive) ? 'text-accent-700' : 'text-slate-700')}>{m.nhan}</span></>}
                    </NavLink>);
                })}
              </div>
            </section>
          ))}
          {phLoc.length > 0 && (
            <section>
              <h3 className="mb-2 px-1 text-[11px] font-bold uppercase tracking-[0.1em] text-slate-400">{hienTai ? 'Chuyển phân hệ' : 'Phân hệ'}</h3>
              <div className="grid grid-cols-4 gap-x-1 gap-y-3">
                {!t && <Link to="/dashboard" onClick={dong} className={o}>{oIcon(LayoutGrid, 'bg-gradient-to-br from-accent-600 to-cham-500 text-white')}<span className="text-[11px] font-medium leading-tight text-slate-700">Trang chủ</span></Link>}
                {phLoc.map((ph) => (
                  <Link key={ph.ma} to={ph.vao} onClick={dong} className={o}>
                    {oIcon(ph.icon, clsx((MAU[ph.mau] || MAU.xanh).cham, 'text-white', ph.ma === hienTai?.ma && 'ring-2 ring-accent-600 ring-offset-2'))}
                    <span className="line-clamp-2 text-[11px] font-medium leading-tight text-slate-700">{ph.ten}</span></Link>))}
              </div>
            </section>
          )}
          {!ds.length && !phLoc.length && <p className="py-10 text-center text-[13px] text-slate-500">Không có chức năng phù hợp</p>}
        </div>

        <div className="shrink-0 border-t border-slate-100 px-4 pb-[calc(env(safe-area-inset-bottom)+12px)] pt-3">
          <div className="flex items-center gap-3">
            <ChuCai chu={chuCaiDau(toi.nhan_vien.ho_ten)} />
            <div className="min-w-0 flex-1"><div className="truncate text-[13.5px] font-semibold">{toi.nhan_vien.ho_ten}</div><div className="truncate text-[11.5px] text-slate-500">{vaiTro} · {congTy?.ten}</div></div>
          </div>
          <div className="mt-3 grid grid-cols-4 gap-2 text-[12px] font-semibold">
            <Link to={`/employees/${toi.nhan_vien.id}`} onClick={dong} className="flex flex-col items-center gap-1 rounded-xl bg-slate-50 py-2 text-slate-700"><BookUser className="size-4" aria-hidden />Hồ sơ</Link>
            <Link to="/change-password" onClick={dong} className="flex flex-col items-center gap-1 rounded-xl bg-slate-50 py-2 text-slate-700"><KeyRound className="size-4" aria-hidden />Mật khẩu</Link>
            <Link to="/integrations/claude" onClick={dong} className="flex flex-col items-center gap-1 rounded-xl bg-slate-50 py-2 text-slate-700"><PlugZap className="size-4" aria-hidden />Claude</Link>
            <button onClick={dangXuat} className="flex flex-col items-center gap-1 rounded-xl bg-rose-50 py-2 text-rose-600"><LogOut className="size-4" aria-hidden />Đăng xuất</button>
          </div>
        </div>
      </div>
    </div>
  );
}

/** Thanh nút dưới đáy (điện thoại): Trang chủ + tối đa 3 mục chính của phân hệ đang mở (ở App Hub: 3 phân hệ, công việc trước) + "Thêm". */
function ThanhDay({ moMenu }) {
  const { ds, hienTai } = usePhanHe();
  const dangChon = useDangChon();
  const muc = mucThanhDay(ds, hienTai);
  const o = 'flex min-w-0 flex-1 flex-col items-center justify-center gap-0.5 text-[10.5px] font-semibold';
  const nut = [{ to: '/dashboard', nhan: 'Trang chủ', icon: LayoutGrid, end: true }, ...muc].map((m) => {
    const Icon = m.icon;
    return (
      <NavLink key={m.to} to={m.to} end={m.end} className={({ isActive }) => clsx(o, dangChon(m, isActive) ? 'text-accent-600' : 'text-slate-500')}>
        {({ isActive }) => <>
          <span className={clsx('flex h-7 w-12 items-center justify-center rounded-full transition-colors', dangChon(m, isActive) && 'bg-accent-50')}><Icon className="size-5" aria-hidden /></span>
          {/* G19: tên dài ("Không gian chung", "Sự kiện – Lịch lắp đặt") xuống dòng thứ hai thay vì cắt "…" */}
          <span className="line-clamp-2 max-w-full px-0.5 text-center leading-[1.15]">{m.nhanNgan || m.nhan}</span></>}
      </NavLink>);
  });
  // "Thêm" là nút tròn nổi ở giữa: ngón cái chạm dễ nhất, mở bảng mọi chức năng
  const giua = (
    <div key="them" className="flex min-w-0 flex-1 justify-center">
      <button onClick={moMenu} aria-label="Tất cả chức năng" aria-haspopup="dialog"
        className="-mt-5 flex flex-col items-center gap-0.5 text-[10.5px] font-semibold text-slate-600">
        <span className="flex size-[52px] items-center justify-center rounded-full bg-gradient-to-br from-accent-600 to-cham-500 text-white shadow-[0_10px_22px_-8px_rgba(79,70,229,.8)] ring-4 ring-white transition-transform active:scale-95">
          <Menu className="size-6" aria-hidden /></span>
        <span className="mt-[3px]">Thêm</span>
      </button>
    </div>
  );
  return (
    <nav aria-label="Menu nhanh" className="relative z-10 flex h-16 shrink-0 bg-white/95 pb-[env(safe-area-inset-bottom)] shadow-[0_-8px_24px_-14px_rgba(15,23,42,.35)] backdrop-blur-md print:hidden md:hidden">
      {/* nút tròn "Thêm" ở giữa (docs/05 mục 11) cả khi phân hệ chỉ có 1–2 mục chính */}
      {[...nut.slice(0, Math.ceil(nut.length / 2)), giua, ...nut.slice(Math.ceil(nut.length / 2))]}
    </nav>
  );
}

const KHOA_GON = 'menu-trai-thu-gon';
export default function AppLayout() {
  const [moMenu, setMoMenu] = useState(false);
  const [gon, setGon] = useState(() => { try { return localStorage.getItem(KHOA_GON) === '1'; } catch { return false; } });
  const doiGon = () => setGon((x) => { try { localStorage.setItem(KHOA_GON, x ? '0' : '1'); } catch { /* trình duyệt chặn lưu: chỉ giữ trong phiên */ } return !x; });
  const [moThem, setMoThem] = useState(false);
  const { congTy } = useAuth();
  const { online, ms } = useSucKhoe();
  const loc = useLocation();
  // trang module (CRM, Sản xuất…): thanh đầu là ô tìm lead / deal, đổi công ty ở bộ lọc trang hoặc menu tài khoản
  const maModule = loc.pathname.match(/^\/modules\/([^/]+)/)?.[1];
  // đổi đường dẫn thì cuộn về đầu (đổi query như ?record= thì không)
  const khungCuon = useRef(null);
  useEffect(() => { khungCuon.current?.scrollTo(0, 0); }, [loc.pathname]);
  useEffect(() => {
    if (!moMenu) return undefined;
    const f = (e) => { if (e.key === 'Escape') setMoMenu(false); };
    window.addEventListener('keydown', f);
    return () => window.removeEventListener('keydown', f);
  }, [moMenu]);
  return (
    <ChatProvider>
    <div className="flex h-full">
      <aside className={clsx('hidden shrink-0 transition-[width] duration-200 print:!hidden lg:block', gon ? 'w-[76px]' : 'w-[264px]')}><ThanhBen gon={gon} doiGon={doiGon} /></aside>
      {moMenu && (
        <div className="fixed inset-0 z-40 lg:hidden">
          <div className="hien-mo absolute inset-0 bg-navy-900/50 backdrop-blur-[4px]" onClick={() => setMoMenu(false)} />
          <aside className="truot-trai absolute inset-y-0 left-0 w-72 shadow-2xl">
            <button onClick={() => setMoMenu(false)} className="absolute right-3 top-5 z-10 rounded-lg p-1.5 text-slate-400 hover:bg-white/10" aria-label="Đóng menu"><X className="size-5" /></button>
            <ThanhBen dong={() => setMoMenu(false)} />
          </aside>
        </div>
      )}
      <div className="flex min-w-0 flex-1 flex-col">
        {/* không backdrop-blur: blur biến thanh đầu thành khung chứa của phần tử fixed → hộp thoại mở từ chuông bị cắt trong khung chuông */}
        {/* z-[35]: tấm thông báo / menu thả từ thanh đầu nằm TRÊN nút chat nổi (z-30), dưới hộp thoại và ngăn thẻ (z-40+) */}
        <header className="z-[35] flex h-16 shrink-0 items-center gap-3 border-b border-slate-200/70 bg-white px-4 print:hidden lg:px-8">
          <button onClick={() => setMoMenu(true)} className="hidden rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 md:block lg:hidden" aria-label="Mở menu"><Menu className="size-5" /></button>
          <span className="lg:hidden"><Logo /></span>
          {maModule ? <OTimThe ma={maModule} /> : <><OTim /><ChonCongTy /></>}
          <div className="ml-auto flex items-center gap-1">
            <TrangThaiMay online={online} ms={ms} /><ChuongThongBao /><TroGiup />
            <span className="mx-1 hidden h-8 w-px bg-slate-200 sm:block" aria-hidden />
            <TaiKhoan />
          </div>
        </header>
        <div ref={khungCuon} className="relative flex min-w-0 flex-1 flex-col overflow-y-auto">{/* relative: phần tử absolute (sr-only…) nằm trong khung cuộn, không kéo dài cả trang */}
          {/* pb-20: đệm đáy cho nút chat nổi không che dòng cuối / nút cuối trang */}
          <main key={loc.pathname} className="vao-trang flex-1 pb-20"><Suspense fallback={<p role="status" className="p-6 text-[13px] text-slate-500">Đang tải…</p>}><Outlet /></Suspense></main>
          {/* G19: max-md:pb-14 + pr-16 — chân trang nằm dưới nút chat nổi, nội dung phía trên cuộn lên khỏi nút */}
          <footer className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-200/70 px-4 py-3 text-xs text-slate-500 print:hidden max-md:pb-14 max-md:pr-16 md:px-8">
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
      <BongBongChat />
    </div>
    </ChatProvider>
  );
}
