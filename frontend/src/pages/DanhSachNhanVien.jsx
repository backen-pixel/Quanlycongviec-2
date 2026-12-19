import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import {
  ArrowDown, ArrowUp, ArrowUpDown, BadgeCheck, ChevronDown, Download, FileSpreadsheet, Hourglass, KeyRound, ListChecks,
  RotateCcw, Search, ShieldCheck, TrendingDown, UserPlus, UserX, X,
} from 'lucide-react';
import api, { loiCua, taiFile } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useCay, danhMucCua } from '../lib/useCay';
import { ngayVN, chuCaiDau } from '../lib/dinhDang';
import { BaoLoi, ChuCai, DauTrang, HuyHieuTrangThai, HuyHieuVaiTro, TheSo } from '../components/HuyHieu';
import PhanTrang from '../components/PhanTrang';
import XemNhanh from '../components/nhanVien/XemNhanh';
import NhapCsv from '../components/nhanVien/NhapCsv';
import HopLoc from '../components/HopLoc';

const LOC_TRONG = { q: '', phong_ban_id: '', khu_vuc_id: '', chuc_danh_id: '', trang_thai: '', tai_khoan: '', hien_nghi: false };
const NHAN_TT = { thu_viec: 'Thử việc', chinh_thuc: 'Chính thức', nghi_viec: 'Nghỉ việc' };
const NHAN_TK = { chua_co: 'Chưa có tài khoản', bi_khoa: 'Tài khoản bị khoá' };

function TieuDeCot({ k, children, sx, doiSx }) {
  const dang = sx.k === k;
  const Icon = !dang ? ArrowUpDown : sx.chieu === 'tang' ? ArrowUp : ArrowDown;
  return (
    <th className="nhan-nho px-4 py-3" aria-sort={dang ? (sx.chieu === 'tang' ? 'ascending' : 'descending') : undefined}>
      {k ? <button onClick={() => doiSx(k)} className="flex items-center gap-1.5 uppercase">{children}<Icon className={clsx('size-3.5', !dang && 'opacity-40')} aria-hidden /></button> : children}
    </th>
  );
}

function MenuHangLoat({ chon, ds, congTy, xong }) {
  const { coQuyen } = useAuth();
  const [mo, setMo] = useState(false);
  const [dangLam, setDangLam] = useState('');
  const thuViec = ds.filter((n) => chon.has(n.id) && n.trang_thai === 'thu_viec');
  async function chinhThuc() {
    setDangLam('Đang xác nhận…');
    for (const n of thuViec) await api.post(`/nhan-vien/${n.id}/chinh-thuc`).catch(() => null);
    setDangLam(''); setMo(false); xong();
  }
  return (
    <div className="relative max-lg:hidden">{/* dạng thẻ (< lg) không có ô chọn: ẩn để khỏi hiện nút luôn mờ */}
      <button onClick={() => setMo(!mo)} disabled={!chon.size} aria-expanded={mo} className="nut nut-phu !bg-accent-50 !text-navy-800 !border-blue-100">
        <ListChecks className="size-4" aria-hidden /> Thao tác hàng loạt{chon.size ? ` (${chon.size})` : ''} <ChevronDown className="size-4" aria-hidden />
      </button>
      {mo && (
        <div className="absolute right-0 top-full z-20 mt-1 w-72 rounded-lg border border-slate-300 bg-white p-1 text-[13px] shadow-[0_4px_6px_-1px_rgba(15,23,42,.08)]">
          <button onClick={() => { taiFile('/nhan-vien/xuat', { cong_ty_id: congTy.id, hien_nghi: '1', ids: [...chon].join(',') }, 'nhan-vien-da-chon.csv'); setMo(false); }}
            className="flex w-full items-center gap-2 rounded px-3 py-2 text-left hover:bg-slate-50"><Download className="size-4" aria-hidden /> Xuất CSV {chon.size} người đã chọn</button>
          {coQuyen('nhan_vien.sua') && (
            <button onClick={chinhThuc} disabled={!thuViec.length || !!dangLam}
              className="flex w-full items-center gap-2 rounded px-3 py-2 text-left hover:bg-slate-50 disabled:opacity-40"><BadgeCheck className="size-4" aria-hidden /> {dangLam || `Xác nhận chính thức (${thuViec.length} người thử việc)`}</button>
          )}
        </div>
      )}
    </div>
  );
}

export default function DanhSachNhanVien() {
  const { congTy, coQuyen } = useAuth();
  const { cay } = useCay();
  const dieuHuong = useNavigate();
  const [params, setParams] = useSearchParams();
  const [loc, setLoc] = useState({ ...LOC_TRONG, q: params.get('q') || '' });
  const [tuKhoa, setTuKhoa] = useState(params.get('q') || '');
  const [trang, setTrang] = useState(1);
  const [soDong, setSoDong] = useState(20);
  const [sx, setSx] = useState({ k: 'ma_nv', chieu: 'tang' });
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [chon, setChon] = useState(new Set());
  const [dangXem, setDangXem] = useState(null);
  const [moNhap, setMoNhap] = useState(false);
  const [lanTai, setLanTai] = useState(0);
  const danhMuc = useMemo(() => danhMucCua(cay, congTy?.id), [cay, congTy?.id]);
  const ctTruoc = useRef(congTy?.id);

  // đổi công ty → bỏ bộ lọc cũ (phòng ban / khu vực của công ty khác). So id cũ thay cho cờ "lần đầu": StrictMode chạy effect
  // hai lần lúc mở màn, cờ lần đầu làm lần hai xoá bộ lọc (mất ?q=) và kéo thêm một lần tải danh sách.
  useEffect(() => {
    if (ctTruoc.current === congTy?.id) return;
    ctTruoc.current = congTy?.id;
    setLoc(LOC_TRONG); setTuKhoa(''); setTrang(1); setDangXem(null);
  }, [congTy?.id]);
  // ô tìm ở thanh trên dẫn tới ?q=…
  useEffect(() => { const q = params.get('q'); if (q !== null) { setTuKhoa(q); setLoc((l) => ({ ...l, q })); setTrang(1); } }, [params]);
  useEffect(() => {
    const t = setTimeout(() => { setLoc((l) => (l.q === tuKhoa ? l : { ...l, q: tuKhoa })); }, 300);
    return () => clearTimeout(t);
  }, [tuKhoa]);
  useEffect(() => { setTrang(1); setChon(new Set()); }, [loc, soDong, sx]);

  const ctId = congTy?.id;
  useEffect(() => {
    if (!ctId) return undefined;
    let huy = false;
    setLoi('');
    const p = { cong_ty_id: ctId, trang, so_dong: soDong, hien_nghi: loc.hien_nghi ? '1' : '0', sap_xep: sx.k, chieu: sx.chieu };
    for (const k of ['q', 'phong_ban_id', 'khu_vuc_id', 'chuc_danh_id', 'trang_thai', 'tai_khoan']) if (loc[k]) p[k] = loc[k];
    api.get('/nhan-vien', { params: p }).then((r) => !huy && setKq(r.data)).catch((e) => !huy && setLoi(loiCua(e)));
    return () => { huy = true; };
  }, [ctId, loc, trang, soDong, sx, lanTai]); // theo id: /auth/toi nạp lại (đối tượng công ty mới, id cũ) không kéo tải lại danh sách

  if (!congTy) return <p className="p-8 text-slate-500">Tài khoản chưa thuộc công ty nào.</p>;

  const datLoc = (k, v) => setLoc({ ...loc, [k]: v });
  const ten = (ds, id) => ds.find((x) => x.id === id)?.ten;
  const chip = [['phong_ban_id', 'Phòng', ten(danhMuc.phongBan, loc.phong_ban_id)], ['khu_vuc_id', 'Khu vực', ten(danhMuc.khuVuc, loc.khu_vuc_id)],
    ['chuc_danh_id', 'Chức danh', ten(danhMuc.chucDanh, loc.chuc_danh_id)], ['trang_thai', 'Trạng thái', NHAN_TT[loc.trang_thai]],
    ['tai_khoan', 'Tài khoản', NHAN_TK[loc.tai_khoan]]].filter(([, , v]) => v);
  const tk = kq?.thong_ke;
  const bienDong = tk ? ((tk.nghi_nam_nay / Math.max(1, tk.dang_lam + tk.nghi_nam_nay)) * 100).toFixed(1) : null;
  const ds = kq?.du_lieu || [];
  const chonHet = ds.length > 0 && ds.every((n) => chon.has(n.id));
  const doiSx = (k) => setSx((s) => ({ k, chieu: s.k === k && s.chieu === 'tang' ? 'giam' : 'tang' }));
  const bamDong = (n) => (window.matchMedia('(min-width: 1536px)').matches ? setDangXem(n) : dieuHuong(`/employees/${n.id}`));
  const thamSoXuat = { cong_ty_id: congTy.id, hien_nghi: loc.hien_nghi ? '1' : '0', ...Object.fromEntries(Object.entries(loc).filter(([k, v]) => v && k !== 'hien_nghi')) };

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Quản trị nhân lực', 'Danh mục nhân sự']} tieuDe="Quản lý Hồ sơ Nhân sự"
        phu={kq && <span className="so flex items-center gap-1.5 rounded-full bg-accent-50 px-3 py-1 text-sm font-semibold text-navy-800"><span className="size-1.5 rounded-full bg-accent-600" aria-hidden />{tk.dang_lam} nhân sự</span>}>
        <MenuHangLoat chon={chon} ds={ds} congTy={congTy} xong={() => setLanTai((x) => x + 1)} />
        {coQuyen('nhan_vien.them') && <button onClick={() => setMoNhap(true)} data-huong-dan="nhap-csv-nhan-vien" className="nut nut-phu !bg-accent-50 !text-navy-800 !border-blue-100"><FileSpreadsheet className="size-4" aria-hidden /> Nhập Excel/CSV</button>}
        <button onClick={() => taiFile('/nhan-vien/xuat', thamSoXuat, 'bao-cao-nhan-su.csv')} className="nut nut-phu !bg-accent-50 !text-navy-800 !border-blue-100"><Download className="size-4" aria-hidden /> Xuất báo cáo</button>
        {coQuyen('nhan_vien.them') && <Link to="/employees/new" data-huong-dan="them-nhan-vien" className="nut nut-chinh"><UserPlus className="size-4" aria-hidden /> Thêm mới nhân sự</Link>}
      </DauTrang>

      <div className="hien-dan mb-6 grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Hợp đồng chính thức" so={tk?.chinh_thuc} icon={ShieldCheck} phu={tk && `${tk.dang_lam} người đang làm việc`} phuMau="text-[#065f46]" />
        <TheSo nhan="Nhân sự thử việc" so={tk?.thu_viec} icon={Hourglass} tong="vang" phu="Cần xác nhận chính thức" phuMau="text-accent-600" />
        <TheSo nhan="Chưa có tài khoản" so={tk?.chua_tai_khoan} icon={KeyRound} tong="xam" phu={tk && (tk.bi_khoa ? `${tk.bi_khoa} tài khoản đang bị khoá` : 'Chưa đăng nhập được hệ thống')} />
        <TheSo nhan="Tỷ lệ biến động NV (năm nay)" so={bienDong != null ? `${bienDong}%` : null} icon={TrendingDown} tong="xanh" phu={tk && `${tk.nghi_nam_nay} người nghỉ trong năm`} />
      </div>

      <div className="the mb-4 flex flex-wrap items-start gap-3 p-4">
        <label className="relative min-w-[240px] flex-1">
          <span className="sr-only">Tìm nhân viên</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tuKhoa} onChange={(e) => setTuKhoa(e.target.value)} placeholder="Tìm theo Họ tên, MNV, Email, Số điện thoại…" className="o-nhap !h-9 !bg-slate-50 pl-9" />
        </label>
        <HopLoc khoa="nhan-vien" tieuDe="Bộ lọc" onXoa={() => setLoc({ ...LOC_TRONG, q: loc.q })}
          chip={[...chip.map(([k, nhan, v]) => ({ khoa: k, nhan: `${nhan}: ${v}`, bo: () => datLoc(k, '') })),
            ...(loc.hien_nghi ? [{ khoa: 'hien_nghi', nhan: 'Gồm người đã nghỉ', bo: () => datLoc('hien_nghi', false) }] : [])]}>
          {[['phong_ban_id', 'Phòng ban', danhMuc.phongBan], ['chuc_danh_id', 'Chức danh', danhMuc.chucDanh], ['khu_vuc_id', 'Chi nhánh / khu vực', danhMuc.khuVuc]].map(([k, nhan, dm]) => (
            <label key={k} className="block"><span className="nhan-truong">{nhan}</span>
              <select value={loc[k]} onChange={(e) => datLoc(k, e.target.value)} className="o-nhap !h-9">
                <option value="">Tất cả</option>
                {dm.map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}
              </select></label>
          ))}
          <label className="block"><span className="nhan-truong">Trạng thái</span>
            <select value={loc.trang_thai || loc.tai_khoan} onChange={(e) => { const v = e.target.value; setLoc({ ...loc, trang_thai: NHAN_TT[v] ? v : '', tai_khoan: NHAN_TK[v] ? v : '' }); }} className="o-nhap !h-9">
              <option value="">Đang làm việc (CT + TV)</option>
              {Object.entries(NHAN_TT).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
              {Object.entries(NHAN_TK).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
            </select></label>
          <label className="flex items-center gap-2 text-[13px] text-slate-700">
            <input type="checkbox" checked={loc.hien_nghi} onChange={(e) => datLoc('hien_nghi', e.target.checked)} className="size-4 accent-accent-600" /> Hiện cả người đã nghỉ việc
          </label>
        </HopLoc>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {!loi && (
        <div className="grid gap-4 2xl:grid-cols-[1fr_380px]">
          <div className="the min-w-0 overflow-hidden">
            <div className="hidden overflow-x-auto lg:block">
              <table className="w-full text-left">
                <thead className="border-b border-slate-200 bg-slate-50/80">
                  <tr>
                    <th className="w-12 px-4 py-3"><input type="checkbox" checked={chonHet} onChange={() => setChon(chonHet ? new Set() : new Set(ds.map((n) => n.id)))} className="size-4 accent-accent-600" aria-label="Chọn tất cả trang này" /></th>
                    <TieuDeCot k="ma_nv" sx={sx} doiSx={doiSx}>Mã NV</TieuDeCot>
                    <TieuDeCot k="ho_ten" sx={sx} doiSx={doiSx}>Họ & tên / Liên hệ</TieuDeCot>
                    <TieuDeCot k="chuc_danh" sx={sx} doiSx={doiSx}>Phòng ban & Vị trí</TieuDeCot>
                    <TieuDeCot sx={sx}>Vai trò</TieuDeCot>
                    <TieuDeCot sx={sx}>Trạng thái</TieuDeCot>
                    <TieuDeCot k="ngay_vao" sx={sx} doiSx={doiSx}>Ngày vào</TieuDeCot>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-200">
                  {!kq && [...Array(8)].map((_, i) => <tr key={i}><td colSpan={7} className="px-4 py-4"><div className="h-6 animate-pulse rounded bg-slate-100" /></td></tr>)}
                  {ds.map((n) => (
                    <tr key={n.id} onClick={() => bamDong(n)} onDoubleClick={() => dieuHuong(`/employees/${n.id}`)}
                      className={clsx('h-16 cursor-pointer border-l-2 hover:border-l-accent-600 hover:bg-slate-50',
                        dangXem?.id === n.id ? 'border-l-accent-600 bg-accent-50/50' : 'border-l-transparent', n.trang_thai === 'nghi_viec' && 'text-slate-400')}>
                      <td className="px-4" onClick={(e) => e.stopPropagation()}>
                        <input type="checkbox" checked={chon.has(n.id)} aria-label={`Chọn ${n.ho_ten}`} className="size-4 accent-accent-600"
                          onChange={() => { const s = new Set(chon); s.has(n.id) ? s.delete(n.id) : s.add(n.id); setChon(s); }} />
                      </td>
                      <td className="so whitespace-nowrap px-4"><span className="rounded bg-accent-50 px-1.5 py-0.5 font-mono text-[13px] font-semibold text-navy-800">{n.ma_nv}</span></td>
                      <td className="px-4">
                        <span className="flex items-center gap-3">
                          <ChuCai chu={chuCaiDau(n.ho_ten)} />
                          <span className="min-w-0">
                            <Link to={`/employees/${n.id}`} onClick={(e) => e.stopPropagation()} className="block font-semibold hover:text-accent-600">{n.ho_ten}</Link>
                            <span className="block truncate text-xs text-slate-500">{n.email || n.so_dien_thoai || '—'}</span>
                          </span>
                        </span>
                      </td>
                      <td className="px-4"><span className="block font-medium">{n.chuc_danh || '—'}</span><span className="block text-xs text-slate-500">{[n.phong_ban, n.khu_vuc].filter(Boolean).join(' · ') || '—'}</span></td>
                      <td className="px-4"><HuyHieuVaiTro vaiTro={n.vai_tro} /></td>
                      <td className="px-4"><HuyHieuTrangThai trangThai={n.trang_thai} ngayNghi={n.ngay_nghi} /></td>
                      <td className="so whitespace-nowrap px-4">{ngayVN(n.ngay_vao)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <ul className="divide-y divide-slate-200 lg:hidden">
              {!kq && <li className="p-4"><div className="h-10 animate-pulse rounded bg-slate-100" /></li>}
              {ds.map((n) => (
                <li key={n.id}>
                  <Link to={`/employees/${n.id}`} className="flex items-center gap-3 p-4">
                    <ChuCai chu={chuCaiDau(n.ho_ten)} />
                    <span className="min-w-0 flex-1">
                      <span className="block font-semibold">{n.ho_ten} <span className="font-mono text-xs text-slate-400">{n.ma_nv}</span></span>
                      <span className="block truncate text-xs text-slate-500">{[n.chuc_danh, n.phong_ban, n.khu_vuc].filter(Boolean).join(' · ') || '—'}</span>
                    </span>
                    <HuyHieuTrangThai trangThai={n.trang_thai} />
                  </Link>
                </li>
              ))}
            </ul>
            {kq && ds.length === 0 && (
              <div className="flex flex-col items-center gap-3 px-4 py-14 text-center">
                <UserX className="size-8 text-slate-300" aria-hidden />
                <p className="font-semibold">{chip.length || tuKhoa ? 'Không có nhân viên khớp bộ lọc' : 'Chưa có nhân viên trong công ty này'}</p>
                {!chip.length && !tuKhoa && coQuyen('nhan_vien.them') && <Link to="/employees/new" className="nut nut-chinh">+ Thêm nhân viên đầu tiên</Link>}
              </div>
            )}
            {kq && kq.tong > 0 && <PhanTrang trang={trang} tong={kq.tong} soDong={soDong} doiTrang={setTrang} doiSoDong={setSoDong} nhan="nhân sự" />}
          </div>
          <div className="hidden 2xl:block"><XemNhanh nv={dangXem} /></div>
        </div>
      )}
      {moNhap && <NhapCsv congTy={congTy} dong={() => setMoNhap(false)} xong={() => setLanTai((x) => x + 1)} />}
    </div>
  );
}
