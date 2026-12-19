import { useCallback, useEffect, useRef, useState } from 'react';
import { useLocation, useParams } from 'react-router-dom';
import clsx from 'clsx';
import {
  ArrowRightLeft, BadgeCheck, EyeOff, CalendarDays, CheckCircle2, FileDown, History, KeyRound, Laptop, Lock, LockOpen, MapPin,
  Loader2, Pencil, Receipt, ShieldCheck, SlidersHorizontal, UserCheck, UserMinus, Users, Workflow,
} from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { cauLoiGhi } from '../lib/cuaGhi';
import { versionMaTran } from '../lib/chonVersion';
import { gopBanNhap } from '../lib/gopBanNhap';
import { chuCaiDau, gioNgayVN, ngayCuaLuc, ngayVN, tenPhamVi, thamNien } from '../lib/dinhDang';
import { guiGhi, hopLeLyDo, lenhKhoaTaiKhoan, lenhQuyenRieng, LY_DO_TOI_THIEU } from '../lib/lenhGhi';
import { moTaNhatKy, loaiNhatKy } from '../lib/nhatKy';
import { napTuanTu } from '../lib/quyenRieng';
import { useCuaGhi } from '../lib/useCuaGhi';
import { BaoLoi, ChuCai, DauTrang, HopThoai, HuyHieuTrangThai, HuyHieuVaiTro, Nhan } from '../components/HuyHieu';
import { useHoiLyDo } from '../components/module/HopLyDo';
import DaiGop from '../components/phanQuyen/DaiGop';
import DaiLech, { useLech } from '../components/phanQuyen/DaiLech';
import { OLyDo } from '../components/phanQuyen/HopLyDo';
import MaTranQuyen, { gocTu, gonQuyenRieng } from '../components/nhanVien/MaTranQuyen';
import { TheHopDong, TheThongTin, TieuDeThe } from '../components/hoSo/TheHoSo';
import TheThue from '../components/hoSo/TheThue';
import { AnDanhHoa, ChoNghiViec, ChuyenCongTac, MatKhauTam } from '../components/hoSo/HopThoaiHoSo';

const TAB = [['thong-tin', 'Tổng quan', Users], ['hop-dong', 'Hợp đồng & Lương', BadgeCheck],
  ['thue', 'Thuế & Người phụ thuộc', Receipt], ['phan-quyen', 'Quyền truy cập', ShieldCheck], ['qua-trinh', 'Quá trình công tác', Workflow]];
// chấm màu trên dòng thời gian nhật ký (chữ mô tả đã nói loại việc, màu chỉ để quét nhanh)
const CHAM_NK = { dang_nhap: 'bg-accent-600', rieng_tu: 'bg-amber-500', quyen: 'bg-violet-500', thay_doi: 'bg-slate-400', canh_bao: 'bg-rose-500' };

/** Thêm / bớt quyền riêng của người này ở công ty hiện tại (chỉ quản lý HST; DB kiểm và ghi nhật ký). */
function SuaQuyenRieng({ nv, hienTai, dong, xong }) {
  const ghi = useCuaGhi();
  const ctId = hienTai.cong_ty_id;
  const tuNv = (ds) => Object.fromEntries((ds || []).filter((r) => r.cong_ty_id === ctId).map((r) => [r.quyen, r.pham_vi]));
  // K7b: version ma trận HST đọc TRƯỚC, quyền riêng (hồ sơ) đọc SAU — tuần tự, không song song — nên version gửi lên không mới hơn dữ liệu
  // đang thấy; có người đổi xen giữa thì lần lưu ra 409 thay vì ghi đè lặng lẽ. Ô khoá (rieng === null) tới khi cả hai lần đọc xong.
  const [mt, setMt] = useState(null);       // ma trận + version của CÙNG lượt đọc tuần tự
  const [rieng, setRieng] = useState(null); // bản nháp quyền riêng; null = chưa tải xong
  const [loiTai, setLoiTai] = useState('');
  const [lyDo, setLyDo] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  // Sau 409 + "Tải lại": backend THAY CẢ BỘ quyền riêng, nên không gửi nguyên bản nháp cũ kèm version mới (xoá thay đổi của người kia).
  // Gộp "ô tôi đã sửa" lên quyền riêng MỚI vừa đọc; ô trùng giữ của máy chủ và hỏi lại (DaiGop). `goc` = quyền riêng máy chủ lúc bắt đầu sửa.
  const goc = useRef(null); const nhapMoiNhat = useRef(null);
  const [gop, setGop] = useState(null);
  const nap = useCallback(async (giuNhap) => {
    const { mt: m, hs } = await napTuanTu(
      () => api.get('/phan-quyen', { params: { he_sinh_thai_id: nv.he_sinh_thai_id } }).then((r) => r.data),
      () => api.get(`/nhan-vien/${nv.id}`).then((r) => r.data));
    const gocMoi = tuNv(hs.quyen_rieng);
    setMt(m);
    if (giuNhap && goc.current && nhapMoiNhat.current) {
      const g = gopBanNhap(goc.current, nhapMoiNhat.current, gocMoi);
      setRieng(g.nhap); setGop({ xungDot: g.xungDot, nguoiKhacDoi: g.nguoiKhacDoi });
    } else { setRieng(gocMoi); setGop(null); }
    goc.current = gocMoi;
  }, [nv.id, nv.he_sinh_thai_id, ctId]); // eslint-disable-line react-hooks/exhaustive-deps
  nhapMoiNhat.current = rieng;
  const chonCuaToi = (k) => {
    const x = gop.xungDot.find((y) => y.khoa === k);
    const s = { ...rieng }; if (x.toi === undefined) delete s[k]; else s[k] = x.toi;
    setRieng(s); setGop({ ...gop, xungDot: gop.xungDot.filter((y) => y.khoa !== k) });
  };
  const { tenQuyen } = useAuth();
  const hienRieng = (v) => (v === undefined ? 'theo vai trò' : v === null ? 'bớt quyền' : (tenPhamVi(v) || v));
  const lech = useLech(() => nap(true));
  useEffect(() => { nap(false).catch((e) => setLoiTai(cauLoiGhi(e, loiCua))); }, [nap]);
  const sanSang = mt != null && rieng != null && versionMaTran(mt) != null;
  const dm = { d: mt, loi: '', gocCua: (vt) => gocTu(mt, vt) };
  async function luu() {
    if (!hopLeLyDo(lyDo)) return setLoi('Nhập lý do đổi (từ 5 ký tự)');
    if (!sanSang) return;
    setDang(true); setLoi(''); lech.xoa();
    try {
      await guiGhi(ghi, api, lenhQuyenRieng, { nvId: nv.id, congTyId: ctId, quyen: gonQuyenRieng(rieng, gocTu(mt, hienTai.vai_tro)), lyDo, version: versionMaTran(mt) });
      xong();
    } catch (e) { if (!lech.bat(e)) setLoi(cauLoiGhi(e, loiCua)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={`Quyền riêng — ${nv.ho_ten}`} rong="max-w-4xl" dong={dong}
      moTa={`Tại ${hienTai.cong_ty?.ten || 'công ty hiện tại'}. Bật / tắt để thêm hoặc bớt so với vai trò; mỗi thay đổi đều ghi nhật ký.`}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dang || !sanSang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu quyền riêng</button></>}>
      {loiTai
        ? <div role="alert" className="flex flex-wrap items-center gap-3 rounded border border-red-200 bg-red-50 px-4 py-2.5 text-[13px] text-red-800">
          <span className="min-w-0 flex-1">{loiTai}</span>
          <button type="button" className="nut nut-phu !h-8" onClick={() => { setLoiTai(''); nap(false).catch((e) => setLoiTai(cauLoiGhi(e, loiCua))); }}>Thử lại</button></div>
        : <MaTranQuyen dm={dm} vaiTro={hienTai.vai_tro} rieng={rieng || {}} onDoi={setRieng} suaDuoc={sanSang} />}
      {mt && versionMaTran(mt) == null &&<p role="alert" className="mt-3 text-[13px] text-amber-800">Chưa đọc được phiên bản ma trận quyền — đóng hộp rồi mở lại.</p>}
      <div className="mt-4"><OLyDo value={lyDo} onChange={(v) => { setLyDo(v); setLoi(''); }} /></div>
      <div className="mt-3 space-y-3"><DaiLech lech={lech} /><DaiGop gop={gop} ten={tenQuyen} hien={hienRieng} chonCuaToi={chonCuaToi} /><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

export default function HoSoNhanVien() {
  const { id } = useParams();
  const { hash } = useLocation();
  const { toi, tenVaiTro, tenQuyen, laQuanTriHst } = useAuth();
  const [nv, setNv] = useState(null);
  const [loi, setLoi] = useState('');
  const [hop, setHop] = useState(null); // 'nghi' | 'chuyen' | {mat_khau_tam}
  const [thongBao, setThongBao] = useState('');
  const [daGuiDeNghi, setDaGuiDeNghi] = useState(null); // 'khoa' | 'mo' của nhân viên đang xem: đã gửi đề nghị (202), chờ duyệt — không cho bấm gửi trùng
  const [hoiLyDo, hopLyDo] = useHoiLyDo();   // lý do gõ tay (khoá / mở khoá tài khoản) trong hộp thoại chung

  const tai = useCallback(() => api.get(`/nhan-vien/${id}`).then((r) => setNv(r.data)).catch((e) => setLoi(loiCua(e))), [id]);
  useEffect(() => { setNv(null); setLoi(''); setDaGuiDeNghi(null); tai(); }, [tai]);
  useEffect(() => { if (nv && hash) document.getElementById(hash.slice(1))?.scrollIntoView({ behavior: 'smooth' }); }, [nv, hash]);

  if (loi) return <div className="p-8"><BaoLoi>{loi}</BaoLoi></div>;
  if (!nv) return <div className="m-8 h-64 animate-pulse rounded-lg bg-slate-100" />;

  // quyền của mình trên ĐÚNG người này, DB đã tính phạm vi (phòng ban / khu vực / người mình quản lý)
  const coQ = (q, ct) => nv.quyen_tren_nv.some((x) => x.quyen === q && (!ct || x.cong_ty_id === ct));
  const laToi = toi.nhan_vien.id === nv.id;
  const hienTai = nv.thanh_vien.find((t) => !t.den_ngay) || nv.thanh_vien[0];
  const tk = nv.tai_khoan;
  const xong = (tb) => { setHop(null); if (tb) setThongBao(tb); tai(); };
  async function taiKhoan(duong, body, tb) {
    setThongBao('');
    try { const { data } = await api.post(`/nhan-vien/${nv.id}/${duong}`, body); if (data.mat_khau_tam) setHop(data); else xong(tb); tai(); } catch (e) { setThongBao(loiCua(e)); }
  }
  // K12 (591): khoá / mở khoá cần HAI NGƯỜI — nút này chỉ GỬI ĐỀ NGHỊ kèm lý do (backend bắt buộc 5–500 ký tự); tài khoản chỉ đổi khi người khác duyệt.
  // Màn đề nghị / duyệt / huỷ / khoá khẩn: lát 2 — PHẢI làm trước khi đưa người dùng thật vào (chưa có chỗ duyệt thì đề nghị nằm đó).
  // Ở lát 1 chỉ chặn gửi trùng: đã gửi một đề nghị thì khoá nút tới khi tải lại trang (chưa đọc được danh sách đề nghị đang chờ).
  async function deNghiKhoa(khoa) {
    if (daGuiDeNghi === (khoa ? 'khoa' : 'mo')) return;
    const ly = await hoiLyDo(khoa ? 'Đề nghị khoá tài khoản' : 'Đề nghị mở khoá tài khoản', true,
      { moTa: 'Cần một người khác duyệt thì mới có hiệu lực. Lý do được ghi nhật ký.', nut: 'Gửi đề nghị', toiThieu: LY_DO_TOI_THIEU });
    if (!ly) return;
    setThongBao('');
    try {
      const { data } = await api.request(lenhKhoaTaiKhoan({ nvId: nv.id, khoa, lyDo: ly }));
      if (data?.cho_duyet) setDaGuiDeNghi(khoa ? 'khoa' : 'mo');
      xong(data?.cho_duyet ? `Đã gửi đề nghị ${khoa ? 'khoá' : 'mở khoá'} tài khoản, chờ người khác duyệt` : `Đã ${khoa ? 'khoá' : 'mở khoá'} tài khoản`);
    } catch (e) { setThongBao(cauLoiGhi(e, loiCua)); }
  }

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Danh sách nhân viên', nv.ma_nv]} />
      {thongBao && <p role="status" className="mb-4 rounded border border-blue-200 bg-accent-50 px-4 py-2.5 text-[13px] text-navy-800">{thongBao}</p>}

      <section className="the mb-6 overflow-hidden">
        <div className="relative h-16 overflow-hidden bg-gradient-to-r from-navy-900 via-[#1e3a8a] to-cham-600 sm:h-20" aria-hidden>
          <span className="pointer-events-none absolute -right-10 -top-24 size-64 rounded-full bg-cham-500/40 blur-3xl" />
        </div>
        {/* điện thoại: ảnh nhỏ nằm trên tên, thông tin chạy hết ngang; từ sm trở lên ảnh bên trái */}
        <div className="flex flex-col gap-4 px-4 pb-5 sm:flex-row sm:flex-wrap sm:items-end sm:gap-6 sm:px-6 sm:pb-6">
          <div className="relative -mt-10 sm:-mt-14 [&>span]:size-20 [&>span]:text-2xl sm:[&>span]:size-28 sm:[&>span]:text-4xl"><ChuCai chu={chuCaiDau(nv.ho_ten)} co="lon" toi /></div>
          {/* basis: chỗ chật thì hàng nút xuống dòng, tên + thông tin không bị bóp từng chữ */}
          <div className="min-w-0 flex-1 sm:basis-[20rem] sm:pt-4">
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="text-[22px] font-bold leading-tight tracking-[-0.02em] sm:text-[26px]">{nv.ho_ten}</h1>
              <span className="so rounded bg-accent-50 px-2 py-0.5 font-mono text-[13px] font-semibold text-navy-800">{nv.ma_nv}</span>
              <HuyHieuTrangThai trangThai={nv.trang_thai} ngayNghi={nv.ngay_nghi} />
              {tk.bi_khoa && <Nhan mau="do" tron>Tài khoản bị khoá</Nhan>}
              {nv.phai_doi_mat_khau && !nv.da_an_danh_luc && <Nhan mau="vang" tron>Chưa đổi mật khẩu tạm</Nhan>}
              {nv.da_an_danh_luc && <Nhan mau="xam" tron>Đã ẩn danh {ngayCuaLuc(nv.da_an_danh_luc)}</Nhan>}
            </div>
            <p className="mt-1 text-[15px] text-slate-600">{hienTai?.chuc_danh?.ten || 'Chưa có chức danh'}</p>
            <div className="mt-2 flex flex-wrap gap-x-5 gap-y-1 text-[13px] text-slate-600">
              <span className="flex items-center gap-1.5"><Users className="size-3.5" aria-hidden />{[hienTai?.phong_ban?.ten, hienTai?.cong_ty?.ten].filter(Boolean).join(' / ') || '—'}</span>
              <span className="flex items-center gap-1.5"><UserCheck className="size-3.5" aria-hidden />Báo cáo trực tiếp: <b>{hienTai?.quan_ly?.ho_ten || '—'}</b></span>
              <span className="so flex items-center gap-1.5"><CalendarDays className="size-3.5" aria-hidden />Gia nhập: {ngayVN(nv.ngay_vao)} (<b className="text-accent-600">{thamNien(nv.ngay_vao, nv.ngay_nghi)}</b>)</span>
              {hienTai?.khu_vuc?.ten && <span className="flex items-center gap-1.5"><MapPin className="size-3.5" aria-hidden />{hienTai.khu_vuc.ten}</span>}
            </div>
          </div>
          <div className="flex flex-wrap gap-2 print:hidden">
            {coQ('nhan_vien.sua') && <a href="#thong-tin" className="nut nut-chinh"><Pencil className="size-4" aria-hidden />Chỉnh sửa hồ sơ</a>}
            {tk.quan_ly_duoc && !nv.da_an_danh_luc && (tk.co
              ? <button onClick={() => taiKhoan('dat-lai-mat-khau')} className="nut nut-nhan"><KeyRound className="size-4" aria-hidden />Cấp lại mật khẩu</button>
              : <button onClick={() => taiKhoan('tai-khoan')} className="nut nut-nhan"><KeyRound className="size-4" aria-hidden />Cấp tài khoản đăng nhập</button>)}
            {coQ('nhan_vien.sua') && nv.trang_thai === 'thu_viec' && <button onClick={() => taiKhoan('chinh-thuc', null, 'Đã xác nhận chính thức')} className="nut nut-phu"><CheckCircle2 className="size-4" aria-hidden />Xác nhận chính thức</button>}
            {hienTai && coQ('nhan_vien.sua', hienTai.cong_ty_id) && nv.trang_thai !== 'nghi_viec' && <button onClick={() => setHop('chuyen')} className="nut nut-phu"><ArrowRightLeft className="size-4" aria-hidden /><span className="max-sm:sr-only">Chuyển phòng ban</span></button>}
            <button onClick={() => window.print()} className="nut nut-phu"><FileDown className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất PDF</span></button>
            {tk.quan_ly_duoc && tk.co && (tk.bi_khoa
              ? <button onClick={() => deNghiKhoa(false)} disabled={daGuiDeNghi === 'mo'} className="nut nut-phu" title={daGuiDeNghi === 'mo' ? 'Đã gửi đề nghị mở khoá, chờ người khác duyệt' : 'Đề nghị mở khoá tài khoản'} aria-label={daGuiDeNghi === 'mo' ? 'Đã gửi đề nghị mở khoá, chờ duyệt' : 'Đề nghị mở khoá tài khoản'}><LockOpen className="size-4" aria-hidden /></button>
              : <button onClick={() => deNghiKhoa(true)} disabled={daGuiDeNghi === 'khoa'} className="nut nut-huy" title={daGuiDeNghi === 'khoa' ? 'Đã gửi đề nghị khoá, chờ người khác duyệt' : 'Đề nghị khoá tài khoản'} aria-label={daGuiDeNghi === 'khoa' ? 'Đã gửi đề nghị khoá, chờ duyệt' : 'Đề nghị khoá tài khoản'}><Lock className="size-4" aria-hidden /></button>)}
            {coQ('nhan_vien.an_danh') && nv.trang_thai === 'nghi_viec' && !nv.da_an_danh_luc && <button onClick={() => setHop('an_danh')} className="nut nut-huy"><EyeOff className="size-4" aria-hidden />Ẩn danh hoá (NĐ 13)</button>}
            {coQ('nhan_vien.sua') && nv.trang_thai !== 'nghi_viec' && !laToi && <button onClick={() => setHop('nghi')} className="nut nut-huy" aria-label="Cho nghỉ việc" title="Cho nghỉ việc"><UserMinus className="size-4" aria-hidden /></button>}
          </div>
        </div>
        <nav className="flex gap-5 overflow-x-auto border-t border-slate-200 px-4 [scrollbar-width:none] max-sm:[mask-image:linear-gradient(to_right,#000_85%,transparent)] sm:px-6 print:hidden" aria-label="Mục hồ sơ">
          {TAB.map(([k, t, Icon]) => (
            <a key={k} href={`#${k}`} className={clsx('flex shrink-0 items-center gap-2 border-b-2 py-3.5 text-[13px] font-semibold', hash === `#${k}` ? 'border-accent-600 text-accent-700' : 'border-transparent text-slate-600 hover:text-navy-900')}>
              <Icon className="size-4" aria-hidden />{t}
            </a>
          ))}
        </nav>
      </section>

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-[minmax(0,1fr)_380px]">
        <div className="min-w-0 space-y-6">
          <TheThongTin nv={nv} suaDuoc={coQ('nhan_vien.sua')} xong={tai} />
          {(laToi || coQ('nhan_vien.xem_rieng_tu')) && <TheHopDong nv={nv} xemDuoc suaDuoc={coQ('nhan_vien.xem_rieng_tu')} />}
          {(laToi || coQ('nhan_vien.xem_rieng_tu')) && <TheThue nv={nv} suaDuoc={coQ('nhan_vien.xem_rieng_tu')} />}

          <section className="the p-6">
            <TieuDeThe id="phan-quyen" icon={ShieldCheck} phu="Liên kết tự động với phân hệ Phân quyền & Vai trò">Phân quyền & Quản trị bảo mật hệ thống</TieuDeThe>
            <div className="mb-5 grid gap-3 sm:grid-cols-3">
              <div className="rounded bg-slate-50 p-4"><div className="nhan-nho !text-[10px]">Tài khoản đăng nhập</div>
                <div className="mt-1 font-semibold">{tk.bi_khoa ? 'Bị khoá' : tk.co ? 'Đã cấp' : 'Chưa cấp'}</div></div>
              <div className="rounded bg-slate-50 p-4"><div className="nhan-nho !text-[10px]">Đăng nhập gần nhất</div>
                <div className="so mt-1 font-semibold">{tk.dang_nhap_gan_nhat ? gioNgayVN(tk.dang_nhap_gan_nhat) : 'Chưa có / không có quyền xem'}</div></div>
              <div className="rounded bg-slate-50 p-4"><div className="nhan-nho !text-[10px]">Xác thực 2 lớp · SSO</div>
                <div className="mt-1 font-semibold text-slate-400">Chưa bật</div></div>
            </div>
            {Object.entries(nv.quyen_theo_vai_tro).map(([vt, ds]) => (
              <div key={vt} className="mb-4">
                <div className="mb-2 flex items-center gap-2 text-[13px] font-semibold">Vai trò được kích hoạt: <HuyHieuVaiTro vaiTro={vt} /></div>
                {vt === 'quan_tri' ? <p className="text-[13px] text-slate-600">Toàn quyền trong công ty.</p>
                  : ds.length === 0 ? <p className="text-[13px] text-slate-500">Vai trò này chưa được cấp quyền nào — chỉ xem được hồ sơ của chính mình.</p>
                    : <div className="flex flex-wrap gap-2">{ds.map(({ quyen, pham_vi }) => <Nhan key={quyen} mau="lam">{tenQuyen(quyen)}{pham_vi !== 'cong_ty' && ` · ${tenPhamVi(pham_vi)}`}</Nhan>)}</div>}
              </div>
            ))}
            {!Object.keys(nv.quyen_theo_vai_tro).length && <p className="text-[13px] text-slate-500">Không còn vị trí đang hiệu lực.</p>}
            {hienTai && !hienTai.den_ngay && hienTai.vai_tro !== 'quan_tri' && (nv.quyen_rieng.length > 0 || laQuanTriHst(nv.he_sinh_thai_id)) && (() => {
              const ds = nv.quyen_rieng.filter((r) => r.cong_ty_id === hienTai.cong_ty_id);
              return (
                <div className="mt-2 rounded-xl border border-amber-200 bg-amber-50/40 p-4">
                  <div className="mb-2 flex flex-wrap items-center gap-2 text-[13px] font-semibold">Quyền riêng của người này
                    <span className="font-normal text-slate-500">— thêm / bớt so với vai trò</span>
                    {laQuanTriHst(nv.he_sinh_thai_id) && <button onClick={() => setHop('quyen')} className="nut nut-phu !h-8 !px-3 ml-auto">
                      <SlidersHorizontal className="size-4" aria-hidden />Thêm / bớt quyền</button>}
                  </div>
                  {ds.length ? <div className="flex flex-wrap gap-2">{ds.map((r) => r.pham_vi
                    ? <Nhan key={r.quyen} mau="xanh">+ {tenQuyen(r.quyen)}{r.pham_vi !== 'cong_ty' && ` · ${tenPhamVi(r.pham_vi)}`}</Nhan>
                    : <Nhan key={r.quyen} mau="do">− {tenQuyen(r.quyen)}</Nhan>)}</div>
                    : <p className="text-[13px] text-slate-500">Không có — đúng theo vai trò.</p>}
                </div>
              );
            })()}
          </section>
        </div>

        <div className="space-y-6">
          <section className="the p-6">
            <h2 className="mb-4 flex items-center justify-between font-semibold">Chỉ số hồ sơ</h2>
            <div className="grid grid-cols-2 gap-3">
              {[['Thâm niên', thamNien(nv.ngay_vao, nv.ngay_nghi)], ['Mốc công tác', nv.thanh_vien.length], ['Vai trò', tenVaiTro(hienTai?.vai_tro)],
                ['Hoạt động ghi nhận', nv.nhat_ky.length]].map(([k, v]) => (
                <div key={k} className="rounded-lg border border-slate-200 p-3"><div className="text-xs text-slate-500">{k}</div><div className="so mt-1 text-base font-bold leading-snug">{v ?? '—'}</div></div>
              ))}
            </div>
          </section>

          <section className="the p-6">
            <TieuDeThe id="qua-trinh" icon={Workflow} phai={<span className="text-xs text-slate-500">{nv.thanh_vien.length} dấu mốc</span>}>Quá trình công tác</TieuDeThe>
            <ol className="relative space-y-5 border-l-2 border-slate-200 pl-5">
              {nv.thanh_vien.map((t) => (
                <li key={t.id} className="relative">
                  <span className={clsx('absolute -left-[27px] top-1 size-3 rounded-full ring-4 ring-white', t.den_ngay ? 'bg-slate-400' : 'bg-accent-600')} aria-hidden />
                  <div className="so text-xs font-semibold text-accent-600">{ngayVN(t.tu_ngay)} – {t.den_ngay ? ngayVN(t.den_ngay) : 'HIỆN TẠI'}</div>
                  <div className="font-semibold">{t.chuc_danh?.ten || 'Chưa có chức danh'}</div>
                  <div className="text-[13px] text-slate-500">{[t.phong_ban?.ten, t.khu_vuc?.ten, t.cong_ty?.ten].filter(Boolean).join(' · ')}</div>
                  {t.quan_ly && <div className="text-xs text-slate-500">Quản lý: {t.quan_ly.ho_ten}</div>}
                  <div className="mt-1"><HuyHieuVaiTro vaiTro={t.vai_tro} /></div>
                </li>
              ))}
            </ol>
          </section>

          <section className="the p-6">
            <TieuDeThe id="nhat-ky" icon={History}>Nhật ký hoạt động gần nhất</TieuDeThe>
            {nv.nhat_ky.length === 0 && <p className="text-[13px] text-slate-500">Chưa có hoặc bạn không có quyền xem nhật ký.</p>}
            <ol className="relative space-y-4 border-l-2 border-slate-100 pl-5">
              {nv.nhat_ky.slice(0, 12).map((r) => (
                <li key={r.id} className="relative text-[13px]">
                  <span className={clsx('absolute -left-[26px] top-1.5 size-2.5 rounded-full ring-4 ring-white', CHAM_NK[loaiNhatKy(r)] || 'bg-slate-400')} aria-hidden />
                  <div className="font-medium text-navy-900">{moTaNhatKy(r)}</div>
                  <div className="text-xs text-slate-500">{r.nguoi} · <span className="so">{gioNgayVN(r.luc)}</span>{r.ly_do && ` · ${r.ly_do}`}</div>
                </li>
              ))}
            </ol>
          </section>

          <section className="the p-6 print:hidden">
            <h2 className="mb-3 flex items-center gap-2 font-semibold"><Laptop className="size-5 text-accent-600" aria-hidden />Thiết bị đang quản lý</h2>
            <p className="text-[13px] text-slate-500">Phân hệ tài sản chưa có.</p>
          </section>
        </div>
      </div>

      {hop === 'nghi' && <ChoNghiViec nv={nv} hienTai={hienTai} dong={() => setHop(null)} xong={() => xong('Đã cho nghỉ việc')} />}
      {hop === 'an_danh' && <AnDanhHoa nv={nv} dong={() => setHop(null)} xong={() => xong('Đã ẩn danh hoá hồ sơ')} />}
      {hop === 'chuyen' && <ChuyenCongTac nv={nv} hienTai={hienTai} dong={() => setHop(null)} xong={() => xong('Đã lưu điều chuyển')} />}
      {hop?.mat_khau_tam && <MatKhauTam kq={hop} dong={() => setHop(null)} />}
      {hopLyDo}
      {hop === 'quyen' && <SuaQuyenRieng nv={nv} hienTai={hienTai} dong={() => setHop(null)} xong={() => xong('Đã lưu quyền riêng')} />}
    </div>
  );
}
