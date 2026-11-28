/**
 * Quản lý phát sinh (248, như QLCV1 CrmPhatSinhPage): mọi việc phát sinh (phân công 245) trên các thẻ của module ở công ty đang chọn.
 * Xem theo Hạn (mặc định — bỏ việc đã xong; kéo thả để dời hạn), Trạng thái, Theo thẻ, Lịch. Bộ lọc thu trong HopLoc (quy tắc giao diện).
 * Trên thẻ việc: đổi trạng thái Chờ → Đang làm → Xong (hỏi trước khi Xong), dời hạn, nhắc người nhận, mở thẻ ở tab Phát sinh.
 * Tạo phát sinh: chọn thẻ rồi dùng hộp Phân công phát sinh của thẻ (KhoiPhanCong). Quyền do hàm SQL quyết (duoc_doi / duoc_sua).
 * 255: che="viec" = trang Giao việc (QLCV1 Công việc CRM / Giao việc CRM): mọi việc của các thẻ (ds_viec_nhom), lọc giai đoạn,
 *   nút Giao việc (chọn thẻ → tên, người làm, hạn). Cả hai chế độ có thêm kiểu xem Theo người.
 * 265 (docs/19): che="du_an" = phân hệ Dự án, không :ma — phát sinh của MỌI module trong chuỗi deal → Sản xuất → Lắp đặt, kể cả thẻ ở
 *   công ty xưởng mình xem được (ds_phat_sinh không module). Thẻ ghi thêm module, công ty, deal gốc; lọc Module; tạo: chọn module rồi thẻ.
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, Navigate, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, BellRing, CalendarClock, CalendarDays, Check, CheckCircle2, ChevronDown, Circle, Clock, Columns3, Layers,
  ListChecks, Loader2, Lock, Plus, RefreshCw, Search, Users, Wrench, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { chuCaiDau, homNay, ngayVN } from '../lib/dinhDang';
import { ymd } from '../lib/lich';
import { useModules } from '../lib/module';
import { MODULE_DU_AN } from '../lib/phanHe';
import { BaoLoi, ChuCai, DauTrang, HopThoai, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import LichThang from '../components/module/LichThang';
import { HopPhanCong } from '../components/module/khoi/KhoiPhanCong';
import ONgay from '../components/ONgay';

const TRANG = { cho: ['Chờ', 'xam', Circle], dang: ['Đang làm', 'lam', Clock], xong: ['Xong', 'xanh', Check] };
const trangThai = (v) => (v.xong ? 'xong' : v.bat_dau_luc ? 'dang' : 'cho');
const KE = { cho: 'dang', dang: 'xong', xong: 'cho' };
const GUI = { cho: { bat_dau: true }, dang: { xong: true }, xong: { xong: false, bat_dau: false } };
const KHOI = { crm: 'CRM', san_xuat: 'Xưởng', lap_dat: 'Lắp đặt' };
const UU_TIEN = { thap: 'Thấp', thuong: 'Thường', cao: 'Cao' };
const XEM = [['han', 'Hạn', AlarmClock], ['trang_thai', 'Trạng thái', Columns3], ['nguoi', 'Theo người', Users], ['the', 'Theo thẻ', Layers], ['lich', 'Lịch', CalendarDays]];
// hai chế độ của trang: Quản lý phát sinh (248) và Giao việc (255)
const CHE = {
  phat_sinh: { ten: 'Quản lý phát sinh', api: '/theo-doi-module/phat-sinh', don: 'việc phát sinh', tab: 'phat_sinh', khoa: 'quan-ly-phat-sinh', tao: 'Tạo phát sinh',
    trong: 'Chưa có việc phát sinh nào. Bấm "Tạo phát sinh", hoặc gõ /task trong bình luận của thẻ.' },
  viec: { ten: 'Giao việc', api: '/theo-doi-module/viec-nhom', don: 'việc', tab: 'cong_viec', khoa: 'giao-viec', tao: 'Giao việc',
    trong: 'Chưa có việc nào trên các thẻ. Bấm "Giao việc" để chọn thẻ và giao việc.' },
  du_an: { ten: 'Quản lý phát sinh', api: '/theo-doi-module/phat-sinh', don: 'việc phát sinh', tab: 'phat_sinh', khoa: 'du-an-phat-sinh', tao: 'Tạo phát sinh',
    trong: 'Chưa có việc phát sinh nào trên thẻ CRM, Sản xuất, Lắp đặt của công ty. Bấm "Tạo phát sinh", hoặc gõ /task trong bình luận của thẻ.' },
};
const sau = (n) => { const d = new Date(); d.setDate(d.getDate() + n); return ymd(d); };

// mốc hạn tính theo ngày (giờ chỉ để biết quá hạn trong hôm nay)
const gioNay = () => { const d = new Date(); return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`; };
const quaHan = (v) => !v.xong && !!v.han && (v.han < homNay() || (v.han === homNay() && !!v.han_gio && v.han_gio < gioNay()));
/** Cột Hạn như QLCV1 inboxDeadline: Quá hạn / Hôm nay / Ngày mai / Tuần này (2–7 ngày) / Tuần sau (8–14) / Sau đó / Chưa có hạn.
 *  tha = hạn mới khi thả thẻ vào cột (null = bỏ hạn); cột không có tha thì không nhận thả. */
const COT_HAN = [
  { k: 'qua_han', ten: 'Quá hạn', mau: 'border-t-rose-500' },
  { k: 'hom_nay', ten: 'Hôm nay', mau: 'border-t-amber-500', tha: () => homNay() },
  { k: 'ngay_mai', ten: 'Ngày mai', mau: 'border-t-accent-600', tha: () => sau(1) },
  { k: 'tuan_nay', ten: 'Tuần này', mau: 'border-t-cham-500', tha: () => sau(5) },
  { k: 'tuan_sau', ten: 'Tuần sau', mau: 'border-t-violet-500', tha: () => sau(10) },
  { k: 'sau_do', ten: 'Sau đó', mau: 'border-t-slate-400' },
  { k: 'khong_han', ten: 'Chưa có hạn', mau: 'border-t-slate-300', tha: () => null },
];
function cotHan(v) {
  if (!v.han) return 'khong_han';
  if (quaHan(v)) return 'qua_han';
  if (v.han <= homNay()) return 'hom_nay';
  if (v.han <= sau(1)) return 'ngay_mai';
  if (v.han <= sau(7)) return 'tuan_nay';
  if (v.han <= sau(14)) return 'tuan_sau';
  return 'sau_do';
}
// vạch màu trái: đỏ quá hạn, vàng còn < 36 giờ, xanh xong
function mauVach(v) {
  if (v.xong) return 'border-l-emerald-500';
  if (quaHan(v)) return 'border-l-rose-500';
  if (v.han && new Date(`${v.han}T${v.han_gio || '23:59'}`) - Date.now() < 36 * 3600e3) return 'border-l-amber-400';
  return 'border-l-slate-200';
}
const chuHan = (v) => (v.han ? `${ngayVN(v.han).slice(0, 5)}${v.han_gio ? ` ${v.han_gio}` : ''}` : 'Chưa có hạn');

export default function QuanLyPhatSinh({ che = 'phat_sinh' }) {
  const { ma } = useParams();
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  const duAn = che === 'du_an';
  const module = duAn ? null : dsModule?.find((m) => m.ma === ma);
  if (!dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  // 265: Dự án = các module ERP công ty có và mình xem được (tạo phát sinh chọn trong số này)
  const dsErp = dsModule.filter((m) => MODULE_DU_AN.includes(m.ma) && coQuyen(`${m.ma}.xem`));
  if (duAn ? !dsErp.length : !module) return <Navigate to="/dashboard" replace />;
  if (!duAn && !coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem module {module.ten}.</BaoLoi></div>;
  return <Trang key={`${congTy.id}-${che}`} ma={ma} module={module} dsModule={dsErp} congTy={congTy} cf={{ ...CHE[che], che }} />;
}

const LOC_TRONG = { phi: '', loai: '', nguon: '', khoi: '', module: '', nguoi: '', tao: '', trang: '', uu_tien: '', gd: '', xong: false };

function Trang({ ma, module, dsModule, congTy, cf }) {
  const duAn = cf.che === 'du_an';
  const { toi } = useAuth();
  const toiId = toi?.nhan_vien?.id;
  const [thamUrl] = useSearchParams();
  // Của tôi / Toàn nhóm (như QLCV1 Planner): thay trang "Việc của tôi" cũ — /modules/crm/my-tasks chuyển về đây với ?cua_toi=1
  const [cuaToi, setCuaToi] = useState(() => { if (thamUrl.get('cua_toi') === '1') return true; try { return localStorage.getItem(`${cf.khoa}.cua_toi`) === '1'; } catch { return false; } });
  const datCuaToi = (x) => { setCuaToi(x); try { localStorage.setItem(`${cf.khoa}.cua_toi`, x ? '1' : '0'); } catch { /* riêng tư */ } };
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState('');           // id việc đang lưu
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [xem, setXem] = useState(() => { try { return localStorage.getItem(`${cf.khoa}.xem`) || 'han'; } catch { return 'han'; } });
  const [hoiXong, setHoiXong] = useState(null);   // việc chờ xác nhận Xong
  const [doiHan, setDoiHan] = useState(null);     // việc đang dời hạn
  const [tha, setTha] = useState(null);           // { v, cot } thả vào cột hạn, chờ xác nhận
  const [tao, setTao] = useState(null);           // null | 'chon' | { the }
  const [nguoiDs, setNguoiDs] = useState([]);
  const di = useNavigate();
  const datXem = (k) => { setXem(k); try { localStorage.setItem(`${cf.khoa}.xem`, k); } catch { /* riêng tư */ } };
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));

  const tai = useCallback(() => api.get(cf.api, { params: { cong_ty_id: congTy.id, ...(module && { module_id: module.id }) } })
    .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }), [cf.api, congTy.id, module?.id]);
  useEffect(() => { tai(); }, [tai]);
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);

  const lam = async (v, fn, xong) => {
    setDang(v.id); setLoi(''); setTb('');
    try { await fn(); if (xong) setTb(xong); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); }
  };
  const doiTrang = (v) => {
    if (trangThai(v) === 'dang') { setHoiXong(v); return; }
    lam(v, () => api.patch(`/ban-ghi/${v.ban_ghi_id}/viec/${v.id}`, GUI[trangThai(v)]));
  };
  const datHan = (v, han, gio) => lam(v, () => api.patch(`/ban-ghi/${v.ban_ghi_id}/viec/${v.id}`, { han, han_gio: han ? gio || null : null }),
    han ? `Đã dời hạn "${v.tieu_de}" sang ${ngayVN(han)}${gio ? ` ${gio}` : ''}.` : `Đã bỏ hạn "${v.tieu_de}".`);
  const nhac = (v) => lam(v, async () => {
    const r = await api.post(`/theo-doi-module/phat-sinh/${v.id}/nhac`);
    if (!r.data.da_gui) throw new Error('Không gửi thêm: người nhận đã được nhắc trong 10 phút qua, hoặc bạn là người nhận duy nhất.');
  }, `Đã nhắc người nhận "${v.tieu_de}".`);
  const ht = { ma, dang, doiTrang, nhac, moDoiHan: setDoiHan, tab: cf.tab, duAn, congTyId: congTy.id };

  // danh sách cho bộ lọc (lấy từ chính dữ liệu đang có)
  const tat = ds || [];
  const dsMod = useMemo(() => [...new Map(tat.filter((v) => v.module_ma).map((v) => [v.module_ma, v.module_ten])).entries()], [tat]);   // 265
  const dsLoai = useMemo(() => [...new Map(tat.filter((v) => v.ps_loai_id).map((v) => [v.ps_loai_id, v.ps_loai])).entries()], [tat]);
  const dsNguoi = useMemo(() => [...new Map(tat.flatMap((v) => [[v.nguoi_lam_id, v.nguoi_lam], ...v.nguoi_cung.map((n) => [n.id, n.ho_ten])]).filter(([k]) => k)).entries()]
    .sort((a, b) => a[1].localeCompare(b[1], 'vi')), [tat]);
  const dsTao = useMemo(() => [...new Map(tat.filter((v) => v.tao_boi_id).map((v) => [v.tao_boi_id, v.tao_boi])).entries()], [tat]);
  const dsGd = useMemo(() => [...new Set(tat.map((v) => v.giai_doan_viec).filter(Boolean))].map((g) => [g, g]), [tat]);   // 255
  const q = tim.trim().toLowerCase();
  const laCuaToi = (v) => v.nguoi_lam_id === toiId || v.nguoi_cung.some((n) => n.id === toiId);
  const loc_ = tat.filter((v) => (!cuaToi || laCuaToi(v)) && (!loc.phi || (loc.phi === 'co') === !!v.co_phi)
    && (!loc.loai || v.ps_loai_id === loc.loai) && (!loc.nguon || v.ps_nguon === loc.nguon) && (!loc.khoi || v.ps_khoi === loc.khoi)
    && (!loc.module || v.module_ma === loc.module)
    && (!loc.nguoi || v.nguoi_lam_id === loc.nguoi || v.nguoi_cung.some((n) => n.id === loc.nguoi)) && (!loc.tao || v.tao_boi_id === loc.tao)
    && (!loc.trang || trangThai(v) === loc.trang) && (!loc.uu_tien || v.uu_tien === loc.uu_tien) && (!loc.gd || v.giai_doan_viec === loc.gd)
    && (!q || [v.tieu_de, v.the, `#${v.so}`, v.nguoi_lam, v.ps_loai, v.giai_doan_viec, v.module_ten, v.cong_ty, v.goc_the].some((s) => s?.toLowerCase().includes(q))));
  const hienXong = xem !== 'han' || loc.xong || loc.trang === 'xong';   // chỉ kiểu Hạn bỏ việc đã xong (như QLCV1 Deadline)
  const dsHien = hienXong ? loc_ : loc_.filter((v) => !v.xong);
  const soThe = new Set(dsHien.map((v) => v.ban_ghi_id)).size;

  const ten = (ds_, k) => ds_.find(([x]) => x === k)?.[1] || '…';
  const chip = [
    loc.phi && { khoa: 'phi', nhan: loc.phi === 'co' ? 'Có phí' : 'Không phí', bo: () => datLoc({ phi: '' }) },
    loc.loai && { khoa: 'loai', nhan: `Loại: ${ten(dsLoai, loc.loai)}`, bo: () => datLoc({ loai: '' }) },
    loc.nguon && { khoa: 'nguon', nhan: loc.nguon === 'khach' ? 'Từ khách' : 'Lỗi nhân viên', bo: () => datLoc({ nguon: '' }) },
    loc.khoi && { khoa: 'khoi', nhan: `Khối: ${KHOI[loc.khoi]}`, bo: () => datLoc({ khoi: '' }) },
    loc.module && { khoa: 'module', nhan: `Module: ${ten(dsMod, loc.module)}`, bo: () => datLoc({ module: '' }) },
    loc.nguoi && { khoa: 'nguoi', nhan: `Nhận: ${ten(dsNguoi, loc.nguoi)}`, bo: () => datLoc({ nguoi: '' }) },
    loc.tao && { khoa: 'tao', nhan: `Tạo bởi: ${ten(dsTao, loc.tao)}`, bo: () => datLoc({ tao: '' }) },
    loc.trang && { khoa: 'trang', nhan: TRANG[loc.trang][0], bo: () => datLoc({ trang: '' }) },
    loc.uu_tien && { khoa: 'uu_tien', nhan: `Ưu tiên ${UU_TIEN[loc.uu_tien]}`, bo: () => datLoc({ uu_tien: '' }) },
    loc.gd && { khoa: 'gd', nhan: `Giai đoạn: ${loc.gd}`, bo: () => datLoc({ gd: '' }) },
    loc.xong && { khoa: 'xong', nhan: 'Gồm việc đã xong', bo: () => datLoc({ xong: false }) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map(([v, t]) => <option key={v} value={v}>{t}</option>)}</select></label>);

  const chuaXong = tat.filter((v) => !v.xong);
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module ? module.ten : 'Dự án', cf.ten]} tieuDe={cf.ten}
        phu={<span className="so text-[13px] text-slate-500">{dsHien.length} {cf.don} · {soThe} thẻ{duAn && ` · ${dsMod.map(([, t]) => t).join(', ') || 'CRM, Sản xuất, Lắp đặt'}`}</span>}>
        <button onClick={() => tai()} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <button onClick={() => setTao('chon')} className="nut nut-chinh" data-huong-dan="tao-phat-sinh-du-an"><Plus className="size-4" aria-hidden />{cf.tao}</button>
      </DauTrang>

      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <TheSo nhan={cf.che === 'viec' ? 'Việc chưa xong' : 'Phát sinh chưa xong'} so={chuaXong.length} icon={cf.che === 'viec' ? ListChecks : Wrench} tong="lam" />
        <TheSo nhan="Quá hạn" so={chuaXong.filter(quaHan).length} icon={AlarmClock} tong="do" />
        <TheSo nhan="Đang làm" so={chuaXong.filter((v) => v.bat_dau_luc).length} icon={Clock} tong="vang" />
        <TheSo nhan="Đã xong" so={tat.length - chuaXong.length} icon={CheckCircle2} tong="xanh" />
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm việc, thẻ, #số, người nhận…" aria-label={`Tìm ${cf.don}`}
            className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <div className="inline-flex rounded-xl bg-slate-100 p-1" role="group" aria-label="Phạm vi việc">
          {[[false, 'Toàn nhóm'], [true, 'Của tôi']].map(([k, t]) => (
            <button key={t} type="button" aria-pressed={cuaToi === k} onClick={() => datCuaToi(k)}
              className={clsx('rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', cuaToi === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              {t}{k && toiId && <span className="so ml-1 text-[11.5px] font-normal text-slate-500">{tat.filter((v) => !v.xong && laCuaToi(v)).length}</span>}</button>))}
        </div>
        <HopLoc khoa={`${cf.khoa}.${ma || 'du-an'}`} chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
          <div className="space-y-2.5">
            <div className="grid grid-cols-2 gap-2">
              {duAn && <div className="col-span-2">{chon('Module', 'module', dsMod)}</div>}
              {cf.che !== 'viec' ? <>
                {chon('Phí', 'phi', [['co', 'Chỉ có phí'], ['khong', 'Chỉ không phí']])}
                {chon('Loại phát sinh', 'loai', dsLoai)}
                {chon('Nguồn', 'nguon', [['khach', 'Phát sinh từ khách'], ['loi_nv', 'Lỗi từ nhân viên']])}
                {chon('Khối phân công', 'khoi', Object.entries(KHOI))}</>
                : <div className="col-span-2">{chon('Giai đoạn của việc', 'gd', dsGd)}</div>}
              {chon('Trạng thái', 'trang', Object.entries(TRANG).map(([k, [t]]) => [k, t]))}
              {chon('Ưu tiên', 'uu_tien', Object.entries(UU_TIEN))}
            </div>
            {chon(cf.che === 'viec' ? 'Người làm' : 'Người nhận xử lý', 'nguoi', dsNguoi)}
            {chon(cf.che === 'viec' ? 'Người tạo việc' : 'Người tạo phát sinh', 'tao', dsTao)}
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.xong}
              onChange={(e) => datLoc({ xong: e.target.checked })} />Hiện cả việc đã xong ở kiểu Hạn</label>
          </div>
        </HopLoc>
        <div className="ml-auto inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kiểu xem">
          {XEM.map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={xem === k} onClick={() => datXem(k)}
              className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', xem === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : !tat.length ? <p className="the p-10 text-center text-[13px] text-slate-500">{cf.trong}</p>
          : xem === 'han' ? <XemHan ds={dsHien} ht={ht} tha={(v, cot) => setTha({ v, cot })} />
            : xem === 'trang_thai' ? <XemTrangThai ds={dsHien} ht={ht} />
              : xem === 'nguoi' ? <XemTheoNguoi ds={dsHien} ht={ht} />
              : xem === 'the' ? <XemTheoThe ds={dsHien} ht={ht} />
                : <LichThang ds={dsHien.map((v) => ({ id: v.id, tieu_de: v.tieu_de, han_chot: v.han, so: v.so, ban_ghi_id: v.ban_ghi_id, module_ma: v.module_ma }))} tenBuoc={{}}
                    donVi="việc" goiY=" — xem ở kiểu Hạn" onMo={(v) => di(`/modules/${v.module_ma || ma}?record=${v.ban_ghi_id}&tab_the=${cf.tab}`)} />}
      {ds && ds.length >= 1000 && <p className="mt-3 text-[12px] text-slate-500">Chỉ hiện 1000 việc (chưa xong trước, gần hạn trước).</p>}

      {hoiXong && (
        <HopThoai tieuDe="Đánh dấu xong?" moTa={hoiXong.tieu_de} dong={() => setHoiXong(null)}
          chan={<><button onClick={() => setHoiXong(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={() => { const v = hoiXong; setHoiXong(null); lam(v, () => api.patch(`/ban-ghi/${v.ban_ghi_id}/viec/${v.id}`, GUI.dang), `Đã xong "${v.tieu_de}".`); }}
              className="nut nut-chinh"><Check className="size-4" aria-hidden />Xong</button></>}>
          <p className="text-[13px] text-slate-600">Việc chuyển sang Xong. Bấm lại nút trạng thái để mở lại nếu cần.</p>
        </HopThoai>)}
      {tha && (
        <HopThoai tieuDe="Dời hạn?" moTa={tha.v.tieu_de} dong={() => setTha(null)}
          chan={<><button onClick={() => setTha(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={() => { const { v, cot } = tha; setTha(null); datHan(v, cot.tha(), v.han_gio); }} className="nut nut-chinh">Dời hạn</button></>}>
          <p className="text-[13px] text-slate-600">{(() => { const h = tha.cot.tha(); return h ? <>Hạn mới: <b className="so">{ngayVN(h)}{tha.v.han_gio && ` ${tha.v.han_gio}`}</b> (cột {tha.cot.ten}).</> : 'Bỏ hạn của việc này.'; })()}</p>
        </HopThoai>)}
      {doiHan && <HopDoiHan v={doiHan} dong={() => setDoiHan(null)} luu={(h, g) => { setDoiHan(null); datHan(doiHan, h, g); }} />}
      {tao === 'chon' && <HopChonThe ma={ma} dsModule={duAn ? dsModule : null} congTyId={congTy.id} tieuDe={cf.tao} dong={() => setTao(null)}
        chon={(the, m) => setTao({ the, module: m })}
        moTa={cf.che === 'viec' ? 'Chọn thẻ (lead / deal / khách) cần giao việc — bước sau điền tên việc, người làm, hạn.'
          : duAn ? 'Chọn module rồi thẻ của công ty đang chọn — bước sau điền nội dung, khối, người nhận, hạn.' : undefined} />}
      {tao?.the && cf.che === 'viec' && (
        <HopGiaoViec the={tao.the} nguoiDs={nguoiDs} dong={() => setTao(null)}
          xong={async (ten) => { setTao(null); setTb(`Đã giao "${ten}" trên thẻ #${tao.the.so}.`); await tai(); }} />)}
      {tao?.the && cf.che !== 'viec' && (
        <HopPhanCong the={{ ...tao.the, cong_ty_id: congTy.id }} module={tao.module || module} nguoiDs={nguoiDs} dong={() => setTao(null)}
          daLuu={async () => { setTao(null); setTb(`Đã tạo phát sinh trên thẻ #${tao.the.so}.`); await tai(); }} taiLai={() => {}} />)}
    </div>
  );
}

function NutTrang({ v, ht }) {
  const k = trangThai(v);
  const [ten, mau, Icon] = TRANG[k];
  return (
    <button type="button" onClick={() => ht.doiTrang(v)} disabled={!v.duoc_doi || !!ht.dang} className="shrink-0 rounded-lg enabled:hover:opacity-80 disabled:cursor-default"
      title={v.duoc_doi ? `Bấm để chuyển sang "${TRANG[KE[k]][0]}"` : 'Chỉ người nhận việc hoặc người sửa được thẻ đổi trạng thái'}
      aria-label={`Trạng thái ${ten}${v.duoc_doi ? `, bấm để chuyển sang ${TRANG[KE[k]][0]}` : ''}: ${v.tieu_de}`}>
      <Nhan mau={mau}>{ht.dang === v.id ? <Loader2 className="size-3 animate-spin" aria-hidden /> : <Icon className="size-3" aria-hidden />}{ten}</Nhan>
    </button>
  );
}

/** Một việc phát sinh: vạch màu theo hạn, trạng thái, tên, thẻ, loại / phí / khối / nguồn, hạn, người nhận, người tạo, nút dời hạn + nhắc. */
function TheViec({ v, ht, keo }) {
  const nguoi = [v.nguoi_lam, ...v.nguoi_cung.map((n) => n.ho_ten)].filter(Boolean);
  const nut = 'rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 hover:text-slate-800 disabled:opacity-40';
  return (
    <article draggable={keo && v.duoc_sua && !v.xong} onDragStart={(e) => { e.dataTransfer.setData('text/viec', v.id); e.dataTransfer.effectAllowed = 'move'; }}
      className={clsx('rounded-xl border border-l-4 border-slate-200 bg-white p-3 shadow-[0_1px_2px_rgba(15,23,42,.05)]', mauVach(v),
        keo && v.duoc_sua && !v.xong && 'cursor-grab active:cursor-grabbing', v.xong && 'opacity-75')}>
      <div className="flex items-start gap-2">
        <NutTrang v={v} ht={ht} />
        <div className="min-w-0 flex-1">
          <p className={clsx('line-clamp-2 text-[13.5px] font-semibold text-slate-900', v.xong && 'line-through decoration-slate-400')}>{v.tieu_de}</p>
          <Link to={`/modules/${v.module_ma || ht.ma}?record=${v.ban_ghi_id}&tab_the=${v.ps_nguon ? 'phat_sinh' : ht.tab}`} className="so block truncate text-[12px] text-slate-500 hover:text-accent-700 hover:underline">
            #{v.so} · {v.the}{v.buoc && ` · ${v.buoc}`}{ht.duAn && v.cong_ty_id !== ht.congTyId && ` · ${v.cong_ty}`}</Link>
          {/* 265: thẻ liên kết (xưởng, đội lắp) — deal gốc ở công ty mình */}
          {v.goc_the && <p className="so truncate text-[11px] text-slate-400">Deal #{v.goc_so} · {v.goc_the}</p>}
        </div>
      </div>
      <div className="mt-2 flex flex-wrap items-center gap-1">
        {ht.duAn && v.module_ten && <span className="rounded-md bg-violet-50 px-1.5 py-0.5 text-[11px] font-semibold text-violet-700">{v.module_ten}</span>}
        {v.ps_loai && <span className="rounded-md bg-slate-100 px-1.5 py-0.5 text-[11px] font-semibold text-slate-700">{v.ps_loai}</span>}
        {v.ps_loai_id && <span className={clsx('rounded-md px-1.5 py-0.5 text-[11px] font-semibold', v.co_phi ? 'bg-amber-50 text-amber-800' : 'bg-slate-50 text-slate-500')}>{v.co_phi ? 'Có phí' : 'Không phí'}</span>}
        {v.ps_khoi && <span className="rounded-md bg-accent-50 px-1.5 py-0.5 text-[11px] font-semibold text-accent-700">{KHOI[v.ps_khoi]}</span>}
        {/* 255: việc thường — giai đoạn của việc, chặn chuyển, checklist */}
        {!v.ps_nguon && v.giai_doan_viec && <span className="rounded-md bg-slate-100 px-1.5 py-0.5 text-[11px] font-semibold text-slate-700">{v.giai_doan_viec}</span>}
        {!v.ps_nguon && v.chan_chuyen && !v.xong && <span className="inline-flex items-center gap-0.5 rounded-md bg-amber-50 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800"><Lock className="size-3" aria-hidden />Chặn</span>}
        {v.so_check > 0 && <span className="so rounded-md bg-slate-50 px-1.5 py-0.5 text-[11px] font-semibold text-slate-600">✓ {v.so_check_xong}/{v.so_check}</span>}
        {v.ps_nguon === 'loi_nv' && <span className="rounded-md bg-rose-50 px-1.5 py-0.5 text-[11px] font-semibold text-rose-700">Lỗi NV{v.ps_khoi_loi && ` · ${KHOI[v.ps_khoi_loi]}`}</span>}
        {v.uu_tien === 'cao' && <span className="rounded-md bg-rose-50 px-1.5 py-0.5 text-[11px] font-semibold text-rose-700">Ưu tiên cao</span>}
      </div>
      <div className="mt-2 flex items-center gap-2 text-[12px]">
        <span className={clsx('so flex items-center gap-1 font-semibold', quaHan(v) ? 'text-rose-700' : v.han ? 'text-slate-700' : 'text-slate-400')}>
          <AlarmClock className="size-3.5" aria-hidden />{chuHan(v)}</span>
        <span className="min-w-0 flex-1 truncate text-slate-600" title={nguoi.join(', ')}>
          {nguoi.length ? <span className="inline-flex items-center gap-1"><ChuCai chu={chuCaiDau(nguoi[0])} co="ti" />{nguoi[0]}{nguoi.length > 1 && ` +${nguoi.length - 1}`}</span> : 'Chưa giao'}</span>
        {!v.xong && <>
          {v.duoc_sua && <button type="button" onClick={() => ht.moDoiHan(v)} disabled={!!ht.dang} className={nut} title="Dời hạn" aria-label={`Dời hạn: ${v.tieu_de}`}><CalendarClock className="size-4" /></button>}
          {(v.nguoi_lam_id || v.nguoi_cung.length > 0) && <button type="button" onClick={() => ht.nhac(v)} disabled={!!ht.dang} className={nut} title="Nhắc người làm" aria-label={`Nhắc người làm: ${v.tieu_de}`}><BellRing className="size-4" /></button>}
        </>}
      </div>
      {v.tao_boi && <p className="mt-1 truncate text-[11px] text-slate-400">Tạo bởi {v.tao_boi} · {ngayVN(v.tao_luc)}</p>}
    </article>
  );
}

function Cot({ ten, so, mau, children, thaVao, nhan }) {
  const [tren, setTren] = useState(false);
  return (
    <section aria-label={ten} onDragOver={(e) => { if (nhan && e.dataTransfer.types.includes('text/viec')) { e.preventDefault(); setTren(true); } }}
      onDragLeave={() => setTren(false)} onDrop={(e) => { setTren(false); const id = e.dataTransfer.getData('text/viec'); if (nhan && id) { e.preventDefault(); thaVao(id); } }}
      className={clsx('flex w-[280px] shrink-0 flex-col rounded-2xl border-t-4 bg-slate-50 p-2', mau, tren && 'ring-2 ring-accent-600')}>
      <h2 className="flex items-center gap-2 px-1.5 pb-2 pt-1 text-[13.5px] font-semibold text-slate-800">{ten}<span className="so text-[12px] font-normal text-slate-500">{so}</span></h2>
      <div className="flex min-h-16 flex-col gap-2">{children}</div>
    </section>
  );
}

function XemHan({ ds, ht, tha }) {
  return (
    <div className="-mx-4 overflow-x-auto px-4 pb-3 md:-mx-8 md:px-8">
      <div className="flex gap-3">
        {COT_HAN.map((c) => {
          const o = ds.filter((v) => cotHan(v) === c.k);
          return (
            <Cot key={c.k} ten={c.ten} so={o.length} mau={c.mau} nhan={!!c.tha}
              thaVao={(id) => { const v = ds.find((x) => x.id === id); if (v && v.duoc_sua && cotHan(v) !== c.k) tha(v, c); }}>
              {o.map((v) => <TheViec key={v.id} v={v} ht={ht} keo />)}
              {!o.length && <p className="px-2 py-4 text-center text-[12px] text-slate-400">{c.tha ? 'Kéo việc vào đây để dời hạn' : 'Không có việc'}</p>}
            </Cot>);
        })}
      </div>
    </div>
  );
}

function XemTrangThai({ ds, ht }) {
  return (
    <div className="-mx-4 overflow-x-auto px-4 pb-3 md:-mx-8 md:px-8">
      <div className="flex gap-3">
        {Object.entries(TRANG).map(([k, [ten]]) => {
          const o = ds.filter((v) => trangThai(v) === k);
          return (
            <Cot key={k} ten={ten} so={o.length} mau={k === 'xong' ? 'border-t-emerald-500' : k === 'dang' ? 'border-t-accent-600' : 'border-t-slate-400'}>
              {o.map((v) => <TheViec key={v.id} v={v} ht={ht} />)}
              {!o.length && <p className="px-2 py-4 text-center text-[12px] text-slate-400">Không có việc</p>}
            </Cot>);
        })}
      </div>
    </div>
  );
}

/** 255: cột theo người làm chính (+ "Chưa giao") — như Planner của QLCV1; người nhiều việc chưa xong đứng trước. */
function XemTheoNguoi({ ds, ht }) {
  const nhom = [...ds.reduce((m, v) => { const k = v.nguoi_lam_id || ''; return m.set(k, [...(m.get(k) || []), v]); }, new Map()).entries()]
    .sort(([a, x], [b, y]) => (a === '' ? 1 : b === '' ? -1 : y.filter((v) => !v.xong).length - x.filter((v) => !v.xong).length));
  return (
    <div className="-mx-4 overflow-x-auto px-4 pb-3 md:-mx-8 md:px-8">
      <div className="flex gap-3">
        {nhom.map(([k, o]) => (
          <Cot key={k || 'chua'} ten={k ? o[0].nguoi_lam : 'Chưa giao'} so={`${o.filter((v) => !v.xong).length} chưa xong${o.some(quaHan) ? ` · ${o.filter(quaHan).length} quá hạn` : ''}`}
            mau={k ? (o.some(quaHan) ? 'border-t-rose-500' : 'border-t-accent-600') : 'border-t-slate-300'}>
            {o.map((v) => <TheViec key={v.id} v={v} ht={ht} />)}
          </Cot>))}
        {!nhom.length && <p className="py-8 text-[13px] text-slate-500">Không có việc.</p>}
      </div>
    </div>
  );
}

function XemTheoThe({ ds, ht }) {
  const [dong, setDong] = useState({});
  const nhom = [...ds.reduce((m, v) => m.set(v.ban_ghi_id, [...(m.get(v.ban_ghi_id) || []), v]), new Map()).values()];
  return (
    <div className="space-y-3">
      {nhom.map((o) => {
        const d = o[0]; const mo = !dong[d.ban_ghi_id];
        const dem = (f) => o.filter(f).length;
        return (
          <section key={d.ban_ghi_id} className="the overflow-hidden">
            <button type="button" onClick={() => setDong((x) => ({ ...x, [d.ban_ghi_id]: mo }))} aria-expanded={mo}
              className="flex w-full flex-wrap items-center gap-x-3 gap-y-1 bg-slate-50/70 px-4 py-3 text-left">
              <ChevronDown className={clsx('size-4 shrink-0 text-slate-400 transition', !mo && '-rotate-90')} aria-hidden />
              <span className="min-w-0 flex-1 truncate text-[14px] font-semibold"><span className="so text-slate-500">#{d.so}</span> {d.the}
                {ht.duAn && d.cong_ty_id !== ht.congTyId && <span className="font-normal text-slate-500"> · {d.cong_ty}</span>}</span>
              {ht.duAn && d.module_ten && <Nhan mau="lam">{d.module_ten}</Nhan>}
              {d.buoc && <Nhan>{d.buoc}</Nhan>}
              <span className="so flex gap-2 text-[12px] text-slate-500">
                <span>Chờ {dem((v) => trangThai(v) === 'cho')}</span><span>Đang {dem((v) => trangThai(v) === 'dang')}</span><span>Xong {dem((v) => v.xong)}</span>
                {dem(quaHan) > 0 && <span className="font-semibold text-rose-700">Quá hạn {dem(quaHan)}</span>}
                {dem((v) => v.xong) === o.length && <span className="font-semibold text-emerald-700">Xong hết</span>}</span>
            </button>
            {mo && <div className="grid gap-2 p-3 sm:grid-cols-2 xl:grid-cols-3">{o.map((v) => <TheViec key={v.id} v={v} ht={ht} />)}</div>}
          </section>);
      })}
      <p className="text-[12px] text-slate-500">{ds.length} việc · {nhom.length} thẻ</p>
    </div>
  );
}

/** Dời hạn như QLCV1 HopDoiHan: ngày, giờ, giờ nhanh, bỏ hạn. */
function HopDoiHan({ v, dong, luu }) {
  const [ngay, setNgay] = useState(v.han || homNay());
  const [gio, setGio] = useState(v.han_gio || '');
  return (
    <HopThoai tieuDe="Dời hạn" moTa={v.tieu_de} dong={dong}
      chan={<>
        {v.han && <button onClick={() => luu(null, null)} className="nut nut-phu mr-auto text-rose-700"><X className="size-4" aria-hidden />Bỏ hạn</button>}
        <button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={() => luu(ngay, gio)} disabled={!ngay} className="nut nut-chinh">Lưu hạn</button></>}>
      <div className="grid grid-cols-2 gap-3">
        <label className="block"><span className="nhan-truong">Ngày</span>
          <input type="date" value={ngay} onChange={(e) => setNgay(e.target.value)} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Giờ (không bắt buộc)</span>
          <input type="time" value={gio} onChange={(e) => setGio(e.target.value)} className="o-nhap" /></label>
      </div>
      <div className="mt-3 flex flex-wrap gap-1.5" aria-label="Giờ nhanh">
        {['08:00', '12:00', '15:00', '17:30'].map((g) => (
          <button key={g} type="button" onClick={() => setGio(g)} aria-pressed={gio === g}
            className={clsx('so h-8 rounded-full border px-3 text-[12.5px] font-semibold', gio === g ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-600 hover:border-slate-300')}>{g}</button>))}
      </div>
    </HopThoai>
  );
}

/** Tạo phát sinh: chọn thẻ (tìm theo tên, SĐT, #số) — rồi mở hộp Phân công phát sinh của thẻ. 265: dsModule = chọn module trước (phân hệ Dự án). */
export function HopChonThe({ ma, dsModule, congTyId, dong, chon, tieuDe = 'Tạo phát sinh', moTa = 'Chọn thẻ (deal / khách) cần phát sinh — bước sau điền nội dung, khối, người nhận, hạn.' }) {
  const [q, setQ] = useState('');
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [mod, setMod] = useState(ma || dsModule?.[0]?.ma);
  useEffect(() => {
    if (!q.trim()) { setDs(null); return undefined; }
    const t = setTimeout(() => api.get('/ban-ghi/tim', { params: { module: mod, q } })
      .then((r) => { setDs(r.data.filter((b) => b.cong_ty_id === congTyId)); setLoi(''); }).catch((e) => setLoi(loiCua(e))), 250);
    return () => clearTimeout(t);
  }, [q, mod, congTyId]);
  return (
    <HopThoai tieuDe={tieuDe} moTa={moTa} dong={dong} rong="max-w-lg"
      chan={<button onClick={dong} className="nut nut-phu">Huỷ</button>}>
      {dsModule && (
        <div className="mb-3 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="group" aria-label="Module">
          {dsModule.map((m) => (
            <button key={m.ma} type="button" aria-pressed={mod === m.ma} onClick={() => { setMod(m.ma); setDs(null); }}
              className={clsx('shrink-0 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', mod === m.ma ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{m.ten}</button>))}
        </div>)}
      <label className="relative block">
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input autoFocus value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tên khách, SĐT hoặc #số thẻ" aria-label="Tìm thẻ" className="o-nhap pl-9" /></label>
      <BaoLoi>{loi}</BaoLoi>
      <ul className="mt-3 max-h-80 divide-y divide-slate-100 overflow-y-auto">
        {ds?.map((b) => (
          <li key={b.id}><button type="button" onClick={() => chon(b, dsModule?.find((m) => m.ma === mod))} className="flex w-full items-center gap-2 rounded-lg px-2 py-2.5 text-left hover:bg-slate-50">
            <span className="so text-[12px] text-slate-500">#{b.so}</span><span className="min-w-0 flex-1 truncate text-[13.5px] font-semibold">{b.tieu_de}</span>
            {b.buoc && <Nhan>{b.buoc}</Nhan>}<ListChecks className="size-4 text-slate-300" aria-hidden /></button></li>))}
        {ds && !ds.length && <li className="py-6 text-center text-[13px] text-slate-500">Không tìm thấy thẻ nào ở công ty này.</li>}
        {!ds && <li className="py-6 text-center text-[13px] text-slate-400">Gõ để tìm thẻ.</li>}
      </ul>
    </HopThoai>
  );
}

/** 255: giao một việc trên thẻ đã chọn — tên, người làm, hạn, giờ, ưu tiên, ghi chú (POST /ban-ghi/:id/viec). */
function HopGiaoViec({ the, nguoiDs, dong, xong }) {
  const [f, setF] = useState({ tieu_de: '', nguoi_lam_id: '', han: '', han_gio: '', uu_tien: 'thuong', mo_ta: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.value }));
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      await api.post(`/ban-ghi/${the.id}/viec`, { tieu_de: f.tieu_de.trim(), nguoi_lam_id: f.nguoi_lam_id || null, han: f.han || null,
        ...(f.han && f.han_gio && { han_gio: f.han_gio }), uu_tien: f.uu_tien, mo_ta: f.mo_ta.trim() || null });
      xong(f.tieu_de.trim());
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Giao việc" moTa={`#${the.so} · ${the.tieu_de}`} dong={dong} rong="max-w-lg"
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button form="giao-viec" disabled={dang || !f.tieu_de.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Giao việc</button></>}>
      <form id="giao-viec" onSubmit={gui} className="space-y-3">
        <BaoLoi>{loi}</BaoLoi>
        <label className="block"><span className="nhan-truong">Tên việc *</span>
          <input autoFocus value={f.tieu_de} onChange={dat('tieu_de')} maxLength={300} placeholder="Vd: Gọi lại khách chốt mẫu tủ" className="o-nhap" /></label>
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Người làm</span>
            <select value={f.nguoi_lam_id} onChange={dat('nguoi_lam_id')} className="o-nhap"><option value="">— Chưa giao —</option>
              {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Ưu tiên</span>
            <select value={f.uu_tien} onChange={dat('uu_tien')} className="o-nhap">{Object.entries(UU_TIEN).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Hạn</span><ONgay value={f.han} onChange={dat('han')} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Giờ (không bắt buộc)</span>
            <input type="time" value={f.han_gio} onChange={dat('han_gio')} disabled={!f.han} className="o-nhap" /></label>
        </div>
        <label className="block"><span className="nhan-truong">Ghi chú</span>
          <textarea value={f.mo_ta} onChange={dat('mo_ta')} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
      </form>
    </HopThoai>
  );
}
