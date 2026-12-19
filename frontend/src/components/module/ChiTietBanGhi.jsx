import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { createPortal } from 'react-dom';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { AlarmClock, ArrowLeft, ArrowRight, Briefcase, Building2, CalendarPlus, Check, Factory, FilePlus2, FileSpreadsheet, Flag, LayoutGrid, PanelLeftClose, PanelLeftOpen, Phone, ShoppingCart, Handshake, History, Info, ListChecks, Loader2, MessageSquare, MessagesSquare, Paperclip, Pencil, Plus, RotateCcw, ShieldCheck, Trash2, UserRoundCog, Users, Workflow, X, XCircle } from 'lucide-react';
import { DongChay } from '../luong/LanChay';
import api, { loiCua } from '../../lib/api';
import { chuCaiDau, gioNgayVN, homNay, ngayCuaLuc, ngayVN } from '../../lib/dinhDang';
import { ymd } from '../../lib/lich';
import ONgay from '../ONgay';
import { chuHanThe, ketThuc, PIPELINE, TEN_PIPELINE, tien, tienGon, useModules, UU_TIEN } from '../../lib/module';
import { useAuth } from '../../lib/auth';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../HuyHieu';
import { NutGhim } from './Kanban';
import DangTuongTac from './DangTuongTac';
import { DongXem, NUT_CHU, OBieuTuong, roiO, TIEU_DE_KHOI, TIEU_DE_NHO } from './Khoi';
import { ChiaLead, KhoiHoiThoai, KhoiKhach } from './KhoiKhach';
import KhoiBinhLuan from './khoi/KhoiBinhLuan';
import KhoiThanhVien from './khoi/KhoiThanhVien';
import KhoiGiaoCheo from './khoi/KhoiGiaoCheo';
import KhoiHanhTrinh from './khoi/KhoiHanhTrinh';
import KhoiSanXuat, { HopBanGiaoLD, HopBanGiaoSX, HopGhiDeCong, LOI_BAN_GIAO, LOI_BAN_GIAO_LD, LOI_CONG } from './khoi/KhoiSanXuat';
import { HopNghiemThu, LOI_NGHIEM_THU } from './khoi/KhoiLapDat';
import KhoiKpi from './khoi/KhoiKpi';
import KhoiPhanCong from './khoi/KhoiPhanCong';
import KhoiTruong from './KhoiTruong';
import KhoiTep, { TepTuCrm } from './khoi/KhoiTep';
import HopSxCon from './khoi/HopSxCon';
import KhoiViec from './khoi/KhoiViec';
import DaiMocHan from './khoi/DaiMocHan';
import DaiTiepNhan from './khoi/DaiTiepNhan';
import HopViecChan from './khoi/HopViecChan';
import HopDatHan from './HopDatHan';
import HopGiaHan from './HopGiaHan';
import HanChotKhach, { useGoiYKhach } from './khoi/HanChotKhach';
import ViecConMo from './ViecConMo';
import KhoiThuMua from './khoi/KhoiThuMua';
import { useHoiLyDo } from './HopLyDo';
import { useHoiThang } from './HopThangDeal';
import { canLyDoLui, laThangDeal } from '../../lib/thangDeal';
import { HopChuyenCongTy, HopSangDeal, HopXoaThe } from './HopThaoTacThe';
import HopDoiCongTyCrm, { DaiDoiCongTy } from './HopDoiCongTyCrm';
import HopNhapExcel from './khoi/HopNhapExcel';
import HopKeHoachSx from './khoi/HopKeHoachSx';
import { TomTatBaoGia } from './khoi/KhoiChungTu';

const luc = gioNgayVN;

const gioNay = () => { const d = new Date(); return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`; };
/** Số ngày từ hôm nay tới ngày ISO (âm = đã quá hạn). gio (241): hạn hôm nay mà đã qua giờ → -0.5 (quá hạn, chưa sang ngày). */
const conNgay = (iso, gio) => {
  const n = Math.round((new Date(`${iso}T00:00`) - new Date(`${homNay()}T00:00`)) / 864e5);
  return n === 0 && gio && gio.slice(0, 5) < gioNay() ? -0.5 : n;
};
const demNguoc = (iso, gio) => { const n = conNgay(iso, gio); return n === 0 ? 'hôm nay' : n === -0.5 ? 'quá giờ' : n > 0 ? `còn ${n} ngày` : `quá ${-n} ngày`; };
const congNgay = (thoiDiem, n) => { const x = new Date(thoiDiem); x.setDate(x.getDate() + n); return ymd(x); };

/** Chip hạn cạnh dải giai đoạn: ngày + đếm ngược ("còn 3 ngày" / "quá 2 ngày"); thẻ đã kết thúc (dem = false) chỉ ghi ngày. */
function ChipHan({ nhan, ngay, gio, dem, title }) {
  const n = dem ? conNgay(ngay, gio) : null;
  return (
    <span title={title} className={clsx('so flex items-center gap-1.5 rounded-full border px-3 py-1 text-[12.5px] font-semibold',   // không shrink-0: màn rất hẹp thì chữ xuống dòng, không tràn ngang
      n < 0 ? 'border-rose-200 bg-rose-50 text-rose-700' : n != null && n <= 3 ? 'border-amber-200 bg-amber-50 text-amber-700' : 'border-slate-200 bg-white text-slate-600')}>
      <AlarmClock className="size-4" aria-hidden />{nhan}: {chuHanThe(ngay, gio)}{dem && ` · ${demNguoc(ngay, gio)}`}</span>
  );
}

// 110: chỉ giai đoạn cùng pipeline với bước thẻ đang đứng (module có pipeline theo khu vực)
const buocCuaThe = (ds, id) => { const pl = ds.find((b) => b.id === id)?.pipeline_id; return pl ? ds.filter((b) => b.pipeline_id === pl) : ds; };
// lưu khu vực có pipeline riêng đưa thẻ sang pipeline khác (110) → cột đích là cột cùng mã ở pipeline thẻ đang đứng
const cotCungMa = (ds, id, b) => buocCuaThe(ds, id).find((g) => g.ma_chuan === b.ma_chuan) || b;

// Dòng thời gian chỉ trả TÊN giai đoạn → dò theo tên trong pipeline của thẻ; hai giai đoạn trùng tên thì không đoán
const theoTen = (ds, ten) => { const x = ds.filter((b) => b.ten === ten); return x.length === 1 ? x[0] : null; };
/** Lịch sử giai đoạn từ dòng thời gian: vao = { id giai đoạn: lần vào gần nhất }, truoc = giai đoạn thẻ đứng ngay trước giai đoạn hiện tại. */
function lichSuBuoc(d, dsBuoc, ht) {
  const cb = d.dong_thoi_gian.filter((x) => (x.loai === 'buoc' || x.loai === 'tao') && x.den_buoc).sort((a, b) => new Date(a.luc) - new Date(b.luc));
  const vao = {};
  for (const x of cb) { const b = theoTen(dsBuoc, x.den_buoc); if (b) vao[b.id] = x.luc; }
  const cuoi = ht && cb.findLast((x) => x.den_buoc === ht.ten);   // lần vào giai đoạn đang đứng — đúng cả khi tên giai đoạn bị trùng
  if (cuoi) vao[ht.id] = cuoi.luc;
  return { vao, truoc: theoTen(dsBuoc, cuoi?.tu_buoc) };
}

/** Thanh tiến trình (như PipelineStepper QLCV1): giai đoạn của MỘT pipeline — pipeline thẻ đang ở — theo thứ tự, vòng tròn nối bằng vạch.
 *  Đã qua (theo lịch sử thật của thẻ hoặc đứng trước giai đoạn hiện tại) = ✓ xanh; hiện tại = tô màu; chưa tới = số thứ tự. Bấm để chuyển.
 *  Giai đoạn thua / huỷ không nằm trên thanh — là nút "Mất / Thua" ở hàng thao tác. vao = { id giai đoạn: lúc thẻ vào } (lichSuBuoc). */
function ThanhTienTrinh({ buoc, hienTai, duoc, chuyen, vao }) {
  const iHt = buoc.findIndex((b) => b.id === hienTai);
  const daQua = (b, i) => b.id !== hienTai && (i < iHt || (iHt < 0 && !!vao[b.id]));
  return (
    // key = giai đoạn đang ở: chuyển giai đoạn thì hoạt họa chạy lại (vòng nảy lần lượt, vạch nối mọc dần tới chỗ mới)
    <ol key={hienTai} className="flex overflow-x-auto pb-1 pt-1" aria-label="Tiến trình giai đoạn">
      {buoc.map((b, i) => {
        const dang = b.id === hienTai; const xong = daQua(b, i);
        return (
          <li key={b.id} className="relative flex min-w-[6.5rem] flex-1 flex-col items-center px-1">
            {i > 0 && <span className="absolute right-1/2 top-6 h-[3px] w-full -translate-y-1/2 overflow-hidden rounded-full bg-slate-200" aria-hidden>
              {(dang || xong) && <span className={clsx('moc-ngang block h-full w-full rounded-full', dang ? 'bg-gradient-to-r from-emerald-400 to-accent-600' : 'bg-emerald-400')}
                style={{ animationDelay: `${i * 90}ms` }} />}</span>}
            <button type="button" disabled={!duoc || dang} onClick={() => chuyen(b)} aria-current={dang ? 'step' : undefined}
              title={vao[b.id] ? `${b.ten} — vào ${luc(vao[b.id])}` : b.ten}
              style={{ animationDelay: `${i * 90}ms` }}
              className={clsx('nay relative z-10 flex size-10 shrink-0 items-center justify-center rounded-full text-[13px] font-bold transition duration-200 enabled:hover:scale-110 enabled:active:scale-95 disabled:cursor-default',
                dang && 'nhip',
                dang ? (b.loai === 'thang' ? 'bg-emerald-600 text-white [--vong:#d1fae5]' : 'bg-accent-600 text-white')
                  : xong ? 'bg-emerald-500 text-white enabled:hover:bg-emerald-600'
                    : 'border-2 border-slate-300 bg-white text-slate-400 enabled:hover:border-accent-600 enabled:hover:text-accent-700')}>
              {xong ? <Check className="size-5" aria-hidden /> : b.loai === 'thang' ? <Flag className="size-4" aria-hidden /> : i + 1}
              <span className="sr-only">{dang ? ' (đang ở)' : xong ? ' (đã qua)' : ''}</span>
            </button>
            <span className={clsx('mt-2 w-full break-words text-center text-[12px] leading-snug', dang ? 'vao-trang font-bold text-navy-900' : xong ? 'font-medium text-emerald-700' : 'text-slate-500')}
              style={dang ? { animationDelay: `${i * 90 + 150}ms` } : undefined}>
              {b.ten}{b.chuyen_sang && <span className="block text-[11px] font-medium text-accent-600">→ {TEN_PIPELINE[b.chuyen_sang]}</span>}</span>
            {vao[b.id] && <span className="so mt-0.5 text-[11px] text-slate-400">{ngayCuaLuc(vao[b.id])}</span>}
          </li>
        );
      })}
    </ol>
  );
}

// màu từng mục trong quạt Thao tác (lớp viết đủ để Tailwind sinh): nền múi, nền khi rê, màu biểu tượng
const MAU_QUAT = {
  xanh: ['fill-accent-50 group-hover/nan:fill-accent-100', 'text-accent-600'],
  vang: ['fill-amber-50 group-hover/nan:fill-amber-100', 'text-amber-600'],
  cham: ['fill-indigo-50 group-hover/nan:fill-indigo-100', 'text-indigo-600'],
  ngoc: ['fill-teal-50 group-hover/nan:fill-teal-100', 'text-teal-600'],
  la: ['fill-emerald-50 group-hover/nan:fill-emerald-100', 'text-emerald-600'],
  dao: ['fill-orange-50 group-hover/nan:fill-orange-100', 'text-orange-600'],
  hong: ['fill-rose-50 group-hover/nan:fill-rose-100', 'text-rose-600'],
  tim: ['fill-violet-50 group-hover/nan:fill-violet-100', 'text-violet-600'],
  do: ['fill-red-100 group-hover/nan:fill-red-200', 'text-red-700'],
};
const MAU_THEO_NUT = { sang: 'xanh', ve: 'vang', giao: 'cham', hen: 'ngoc', excel: 'la', du_an: 'cham', ke_hoach: 'tim', phat_sinh_sx: 'la', xuong_khac: 'tim', cong_ty: 'dao', xoa: 'do' };
const diem = (r, a) => [r * Math.cos(a * Math.PI / 180), r * Math.sin(a * Math.PI / 180)].map((v) => v.toFixed(2)).join(' ');
/** Múi quạt (vành khuyên) từ góc a0 xuống a1 (độ, trục y hướng xuống nên góc dương là phía dưới). */
const mui = (r, R, a0, a1) => `M${diem(R, a0)} A${R} ${R} 0 0 0 ${diem(R, a1)} L${diem(r, a1)} A${r} ${r} 0 0 1 ${diem(r, a0)} Z`;

/** Nút "Thao tác" gom các thao tác của thẻ: rê chuột (hoặc bấm / Tab tới) thì xoè thành hình quạt góc phần tư, tâm ở nút,
 *  mỗi thao tác một múi có khung trắng ngăn cách và màu riêng (MAU_QUAT). nut: [{ k, ten, Icon, bam, kieu?, goiY }]. Esc / rời chuột thì thu lại. */
function MenuTron({ nut: nutGoc, tat }) {
  const [mo, setMo] = useState(false);
  // Huỷ / Xoá (kieu 'do') luôn nằm cuối
  const nut = [...nutGoc.filter((x) => x && x.kieu !== 'do'), ...nutGoc.filter((x) => x && x.kieu === 'do')];
  const n = nut.length;
  const P = 14; const rad = Math.PI / 180;
  // bên nào của nút còn nhiều chỗ thì quạt mở về bên đó (đo lại khi mở / đổi cỡ cửa sổ)
  const goc = useRef(null);
  const tam = useRef(null);   // danh sách trượt (điện thoại) — nằm ở body qua portal, ngoài goc
  const [veTrai, setVeTrai] = useState(true);
  // bấm ra ngoài thì đóng
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (!goc.current?.contains(e.target) && !tam.current?.contains(e.target)) setMo(false); };
    // Esc khi tiêu điểm không ở trong menu (Safari / iPad không đặt tiêu điểm vào nút khi bấm): chỉ đóng menu, chặn Esc của ngăn thẻ
    const esc = (e) => { if (e.key === 'Escape') { e.stopPropagation(); setMo(false); } };
    document.addEventListener('mousedown', f); window.addEventListener('keydown', esc, true);
    return () => { document.removeEventListener('mousedown', f); window.removeEventListener('keydown', esc, true); };
  }, [mo]);
  useLayoutEffect(() => {
    const do_ = () => {
      const b = goc.current?.getBoundingClientRect(); if (!b) return;
      const tam = b.left + b.width / 2; setVeTrai(tam >= window.innerWidth - tam);
    };
    do_(); window.addEventListener('resize', do_);
    return () => window.removeEventListener('resize', do_);
  }, [mo]);
  if (!n) return null;
  // quạt tâm đúng ở nút, rộng 100°: mở xuống-trái (176° → 76°) hoặc xuống-phải (104° → 4°).
  // ≤ 3 thao tác: một vòng; nhiều hơn: hai vòng, chia số mục theo độ dài cung (vòng ngoài dài gấp đôi → nhận gấp đôi)
  // để múi nào cũng đủ rộng cho biểu tượng + 2 dòng chữ, không tràn sang múi bên.
  const [A0, A1] = veTrai ? [176, 76] : [104, 4];
  const trongN = n > 3 ? Math.max(1, Math.round(n / 3)) : n;
  const vong = n > 3 ? [{ tu: 0, so: trongN, r: 70, R: 180 }, { tu: trongN, so: n - trongN, r: 186, R: 320 }] : [{ tu: 0, so: n, r: 70, R: 220 }];
  const Rmax = vong.at(-1).R; const ngoai = Rmax + 8;   // mép khung ngoài
  const xs = [A0, A1].map((g) => ngoai * Math.cos(g * rad));
  const xMin = Math.min(...xs, 0) - P; const xMax = Math.max(...xs, 0) + P; const cao = ngoai + P;
  const muiCua = (i) => { const v = vong.find((x) => i >= x.tu && i < x.tu + x.so); const buoc = (A0 - A1) / v.so; const a0 = A0 - (i - v.tu) * buoc; return { ...v, a0, a1: a0 - buoc, buoc }; };
  const bam = (x) => { setMo(false); x.bam(); };
  const mauCua = (x) => MAU_QUAT[MAU_THEO_NUT[x.k] || (x.kieu === 'do' ? 'hong' : 'xanh')];
  return (
    <div ref={goc} className="relative z-30 shrink-0 max-sm:ml-auto"
      onKeyDown={(e) => { if (e.key === 'Escape' && mo) { e.stopPropagation(); setMo(false); } }}>
      <button type="button" onClick={() => setMo(!mo)} aria-expanded={mo} aria-haspopup="menu" disabled={tat}
        className={clsx('relative z-20 flex h-10 items-center gap-2 rounded-full pl-2.5 pr-4 text-[13px] font-semibold shadow-sm transition',
          mo ? 'bg-navy-900 text-white' : 'bg-accent-600 text-white hover:bg-accent-700')}>
        <span className={clsx('flex size-6 items-center justify-center rounded-full bg-white/20 transition-transform duration-300', mo && 'rotate-45')}>
          {mo ? <Plus className="size-4" aria-hidden /> : <LayoutGrid className="size-3.5" aria-hidden />}</span>
        Thao tác<span className="so rounded-full bg-white/20 px-1.5 text-[11px]">{n}</span>
      </button>
      <svg role="menu" aria-label="Thao tác thẻ" viewBox={`${xMin} ${-P} ${xMax - xMin} ${cao + P}`} width={xMax - xMin} height={cao + P}
        className="absolute left-1/2 top-1/2 drop-shadow-[0_18px_30px_rgba(15,23,42,.28)] transition duration-300 ease-out max-md:hidden"
        style={{ transform: `translate(${xMin}px, ${-P}px) scale(${mo ? 1 : 0.55})`, transformOrigin: `${-xMin}px ${P}px`, opacity: mo ? 1 : 0,
          pointerEvents: mo ? 'auto' : 'none', visibility: mo ? 'visible' : 'hidden', transitionProperty: 'transform, opacity, visibility' }}>
        {/* khung ngoài: một vành trắng viền xám ôm cả quạt */}
        <path d={mui(vong[0].r - 8, ngoai, A0 + 1.5, A1 - 1.5)} className="fill-white stroke-slate-200" strokeWidth="1.5" />
        {nut.map((x, i) => {
          const { r, R, a0, a1, buoc } = muiCua(i); const giua = (a0 + a1) / 2; const rg = (r + R) / 2;
          const [cx, cy] = [rg * Math.cos(giua * Math.PI / 180), rg * Math.sin(giua * Math.PI / 180)];
          const [nen, chu] = mauCua(x);
          // khung chữ vuông nằm gọn trong múi: cạnh ≈ 0,74 × cung giữa múi (hai múi kề nhau không chồng), không quá dày vành
          const cung = (buoc * rad) * rg; const rong = Math.min(100, cung * 0.74); const cao = Math.min(R - r - 14, Math.max(54, cung * 0.74));
          return (
            <g key={x.k} role="menuitem" tabIndex={mo && !tat ? 0 : -1} aria-label={x.ten} aria-disabled={tat || undefined}
              onClick={() => !tat && bam(x)} onKeyDown={(e) => { if (!tat && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); bam(x); } }}
              className="group/nan cursor-pointer outline-none" style={{ opacity: mo ? 1 : 0, transition: 'opacity .25s', transitionDelay: mo ? `${60 + i * 35}ms` : '0ms' }}>
              <title>{x.goiY || x.ten}</title>
              <path d={mui(r, R, a0, a1)} strokeWidth="3" strokeLinejoin="round"
                className={clsx('stroke-white transition-colors group-focus-visible/nan:stroke-accent-600', nen)} />
              <foreignObject x={cx - rong / 2} y={cy - cao / 2} width={rong} height={cao} className="pointer-events-none">
                <div className="flex h-full flex-col items-center justify-center gap-1 text-center">
                  <span className={clsx('flex size-6 shrink-0 items-center justify-center rounded-full bg-white shadow-sm ring-1 ring-black/5 transition-transform group-hover/nan:scale-110', chu)}>
                    <x.Icon className="size-4" aria-hidden /></span>
                  <span className="line-clamp-2 w-full break-words text-[11px] font-semibold leading-tight text-slate-700">{x.ten}</span>
                </div>
              </foreignObject>
            </g>
          );
        })}
      </svg>
      {/* điện thoại: quạt rộng ~400px không vừa màn 375px (mất nút) → danh sách trượt từ dưới lên.
          Portal ra body: ngăn thẻ có transform (truot-phai) làm "fixed" bám theo ngăn thay vì màn hình */}
      {mo && createPortal(
        <div ref={tam} className="fixed inset-0 z-50 md:hidden">
          <div className="hien-mo absolute inset-0 bg-navy-900/50" onClick={() => setMo(false)} />
          <div role="menu" aria-label="Thao tác thẻ"
            className="absolute inset-x-0 bottom-0 max-h-[80vh] overflow-y-auto rounded-t-3xl bg-white px-3 pt-2.5 pb-[max(0.75rem,env(safe-area-inset-bottom))] shadow-2xl">
            <div className="mx-auto mb-2 h-1.5 w-10 rounded-full bg-slate-300" aria-hidden />
            {nut.map((x) => (
              <button key={x.k} type="button" role="menuitem" disabled={tat} onClick={() => bam(x)}
                className={clsx('flex min-h-12 w-full items-center gap-3 rounded-xl px-3 text-left text-[15px] font-semibold hover:bg-slate-50 disabled:opacity-50',
                  x.kieu === 'do' ? 'text-red-700' : 'text-slate-800')}>
                <x.Icon className={clsx('size-5 shrink-0', mauCua(x)[1])} aria-hidden />{x.ten}</button>
            ))}
          </div>
        </div>, document.body,
      )}
    </div>
  );
}

/** Quy trình liên module (023): yêu cầu duyệt của bản ghi này và các bản ghi đã bàn giao đi / nhận về (tóm tắt, không có tiền). */
function QuyTrinh({ d, goi, dong }) {
  const [hoiLyDo, hopLyDo] = useHoiLyDo();
  if (!d.lien_ket?.length && !d.cho_duyet?.length) return null;
  const duyet = async (r, dongY) => {
    const ly = dongY ? undefined : await hoiLyDo('Từ chối yêu cầu duyệt', true, { moTa: 'Lý do gửi kèm kết quả cho người yêu cầu.', nut: 'Từ chối' });
    if (!dongY && !ly) return;
    goi(() => api.post(`/luong/cho-duyet/${r.id}`, { dong_y: dongY, ly_do: ly }));
  };
  return (
    <div className="the p-5">
      {hopLyDo}
      <h3 className={clsx(TIEU_DE_KHOI, 'mb-3')}><Workflow aria-hidden />Quy trình</h3>
      <ul className="space-y-2">
        {d.cho_duyet.map((r) => (
          <li key={r.id} className={clsx('rounded-lg border px-3 py-2 text-[12.5px]', r.trang_thai === 'cho' ? 'border-violet-200 bg-violet-50' : r.trang_thai === 'dong_y' ? 'border-emerald-200 bg-emerald-50' : 'border-rose-200 bg-rose-50')}>
            <div className="flex items-center gap-1.5 font-semibold"><ShieldCheck className="size-3.5" aria-hidden />
              {r.trang_thai === 'cho' ? `Chờ ${r.vai_tro || 'người có thẩm quyền'} duyệt` : r.trang_thai === 'dong_y' ? `Đã duyệt — ${r.nguoi_duyet || ''}` : `Bị từ chối — ${r.nguoi_duyet || ''}`}</div>
            {r.ly_do && <div className="text-slate-600">Lý do: {r.ly_do}</div>}
            {r.duyet_duoc && (
              <div className="mt-2 flex gap-2">
                <button onClick={() => duyet(r, true)} className="nut nut-chinh !h-8 !px-3 text-[12.5px]"><Check className="size-4" aria-hidden />Đồng ý</button>
                <button onClick={() => duyet(r, false)} className="nut nut-huy !h-8 !px-3 text-[12.5px]"><X className="size-4" aria-hidden />Từ chối</button>
              </div>
            )}
          </li>
        ))}
        {d.lien_ket.map((x) => {
          const noiDung = <>
            <span className="flex items-center gap-1 text-[11px] font-semibold uppercase tracking-wide text-slate-400">
              {x.chieu === 'di' ? <><ArrowRight className="size-3" aria-hidden />Đã bàn giao sang</> : <><ArrowLeft className="size-3" aria-hidden />Nhận từ</>} {x.module}{x.cong_ty && ` · ${x.cong_ty}`}</span>
            <span className="block truncate font-semibold text-navy-900">#{x.so} {x.tieu_de}</span>
            <span className="text-slate-500">Đang ở: <b className={clsx(x.buoc_loai === 'thang' ? 'text-emerald-700' : x.buoc_loai === 'huy' ? 'text-rose-600' : 'text-slate-700')}>{x.buoc}</b>
              {x.phu_trach && ` · ${x.phu_trach}`}{x.han_chot && ` · hẹn ${ngayVN(x.han_chot)}`}</span>
          </>;
          return (
            <li key={`${x.chieu}-${x.id}`}>
              {x.mo_duoc
                ? <Link to={`/modules/${x.module_ma}?record=${x.id}`} onClick={dong} className="block rounded-lg border border-slate-200 px-3 py-2 text-[12.5px] hover:border-accent-600/50 hover:bg-accent-50/40">{noiDung}</Link>
                : <div className="rounded-lg border border-dashed border-slate-200 px-3 py-2 text-[12.5px]">{noiDung}</div>}
            </li>
          );
        })}
      </ul>
    </div>
  );
}

/** Nhật ký quy trình của việc này (025): các bước luồng đã chạy — để biết vì sao chưa bàn giao / chưa nhắc. Ẩn khi trống; đóng sẵn vì ít dùng. */
function NhatKyQuyTrinh({ id, lanTai }) {
  const [ds, setDs] = useState([]);
  useEffect(() => { api.get('/luong/nhat-ky', { params: { ban_ghi_id: id } }).then((r) => setDs(r.data)).catch(() => setDs([])); }, [id, lanTai]);
  if (!ds.length) return null;
  return (
    <details className="the p-4">
      <summary className="-m-4 p-4 text-[13px] font-semibold text-slate-700">Nhật ký quy trình ({ds.length} bước)</summary>
      <ul className="mt-3 space-y-1.5">{ds.map((r) => <DongChay key={r.id} r={r} />)}</ul>
    </details>
  );
}

/** ModulePage đặt key = id thẻ: đổi thẻ khi ngăn đang mở thì mọi trạng thái (tab, nháp, ô đang sửa) làm lại từ đầu.
 *  ghim / onGhim: ghim riêng của người xem (080) — chỉ truyền khi thẻ có trong danh sách đang tải. khuVucDs: khu vực của công ty. */
// 487: tên kèm chức danh · phòng ban (ca 3: danh sách "Đổi phụ trách" không biết ai là Sale)
const tenKemVai = (n) => [n.ho_ten, [n.chuc_danh, n.phong_ban].filter(Boolean).join(' · ')].filter(Boolean).join(' — ');

export default function ChiTietBanGhi({ id, module, nguoiDs, khuVucDs = [], ghim, onGhim, dong, daDoi, khac, tabDau = null, viecDau = null }) {   // viecDau: id việc cần trỏ tới (trang dự án)
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [suaTen, setSuaTen] = useState(false);
  const [tab, setTab] = useState(tabDau);     // null = tab làm việc đầu tiên của module; trang dự án mở thẳng tab (vd. 'phat_sinh')
  const [suaTt, setSuaTt] = useState(false);  // mục Thông tin: false = xem dạng chữ
  const [hoiMoLai, setHoiMoLai] = useState(false);
  const [hoiLui, setHoiLui] = useState(null);  // giai đoạn lùi về đang chờ xác nhận
  const [chan, setChan] = useState(null);      // { b, ly }: lần chuyển bị việc chặn → hộp việc chặn (240)
  const [banGiaoLd, setBanGiaoLd] = useState(null);   // 262: cột "Bàn giao Lắp đặt" của Sản xuất
  const [ghiDe, setGhiDe] = useState(null);   // 262: { b, ly }: cổng giao hàng chặn, người có quyền chốt ghi đè
  const [banGiao, setBanGiao] = useState(null);   // giai đoạn có cờ "Bàn giao Sản xuất" mà deal chưa có thẻ Sản xuất → hộp bàn giao (260)
  const [giaHan, setGiaHan] = useState(null);   // 296: { han_chot, han_gio } — dời hạn đã có thì hỏi bên gây trễ + lý do
  // 405: thẻ CRM / Sản xuất / Lắp đặt đã có hạn — mọi ô đổi hạn (kể cả bỏ hạn) đi qua hộp Gia hạn; máy chủ cũng bắt
  const hoiLyDoHan = ['crm', 'san_xuat', 'ldvc'].includes(module.ma);
  const [hopHan, setHopHan] = useState(null);  // { b, ly }: giai đoạn bắt đặt hạn mà thẻ chưa có hạn → hộp "Đặt hạn cho thẻ" (241)
  // ?appointment=1 (kéo thẻ trên Kanban vào giai đoạn "Tự mở tạo lịch hẹn"): đọc một lần rồi xoá khỏi URL
  const [thamUrl, setThamUrl] = useSearchParams();
  const dieuHuong = useNavigate();
  const [henCho, setHenCho] = useState(() => thamUrl.get('appointment') === '1');
  useEffect(() => { if (thamUrl.has('appointment')) setThamUrl((t) => { const x = new URLSearchParams(t); x.delete('appointment'); return x; }, { replace: true }); }, [thamUrl, setThamUrl]);
  // ?card_tab=<tab> (248: trang Quản lý phát sinh mở thẻ ở tab Phát sinh): đặt tab một lần rồi xoá khỏi URL
  useEffect(() => {
    const t = thamUrl.get('card_tab');
    if (!t) return;
    setTab(t); setThamUrl((u) => { const x = new URLSearchParams(u); x.delete('card_tab'); return x; }, { replace: true });
  }, [thamUrl, setThamUrl]);
  // ?to_deal=<giai đoạn> (kéo thẻ Lead sang Deal trên Kanban): mở hộp chuyển Deal một lần rồi xoá khỏi URL
  const [sangCho] = useState(() => thamUrl.get('to_deal'));
  useEffect(() => { if (thamUrl.has('to_deal')) setThamUrl((t) => { const x = new URLSearchParams(t); x.delete('to_deal'); return x; }, { replace: true }); }, [thamUrl, setThamUrl]);
  const [lanViec, setLanViec] = useState(0);   // tăng → khối Việc tải lại
  const [hopGiao, setHopGiao] = useState(false);
  // 244: thao tác thẻ — hộp chuyển công ty / xoá / nhập báo giá Excel, điều kiện sang Deal còn thiếu, thông báo xong
  const [hopTt, setHopTt] = useState(null);       // 'cong_ty' | 'xoa' | 'excel'
  const [sangDeal, setSangDeal] = useState(null);   // giai đoạn đích khi Lead → Deal: mở hộp chuyển (như QLCV1)
  const [tb, setTb] = useState('');
  // cột thông tin (lg): thu gọn còn dải 104px chỉ thông tin cơ bản nhất (tên khách, tên người phụ trách hiện thẳng) — nhớ cho lần mở thẻ sau
  const [oNhanh, setONhanh] = useState(null);   // ô sửa nhanh đang mở ở dải thu gọn ('gia_tri')
  const oNgayNhanh = useRef(null);
  const [gonTt, setGonTt] = useState(() => { try { return localStorage.getItem('the.thong-tin-gon') === '1'; } catch { return false; } });
  const doiGonTt = () => setGonTt((x) => { try { localStorage.setItem('the.thong-tin-gon', x ? '0' : '1'); } catch { /* chặn lưu: chỉ giữ trong phiên */ } return !x; });   // hộp "Chuyển người phụ trách" (QLCV1: người + khu vực)
  const [lanHen, setLanHen] = useState(0);         // tăng → khối Lịch hẹn ở tab Phát sinh mở form tạo
  const { coQuyen, laQuanTriHst } = useAuth();
  // 275: quyền riêng của module (Bàn giao, Đặt xưởng, Ghi đè cổng…) — chỉ để ẩn / hiện nút; hàm SQL quyết theo phạm vi trên thẻ
  const coQ = (ma) => !!d && (coQuyen(ma, d.cong_ty_id) || laQuanTriHst(d.he_sinh_thai_id));
  const dsModCt = useModules(d?.cong_ty_id);
  const [khach, setKhach] = useState(null);   // khách của thẻ (KhoiKhach báo lên) và số tin nhắn (KhoiHoiThoai báo lên) → có hiện tab Hội thoại không
  const [soTin, setSoTin] = useState(null);   // null = chưa tải xong → cứ hiện tab (Marketing: Hội thoại là tab mặc định, không để nhảy từ Bình luận sang; lỗi tải cũng còn thấy)
  const [hoiLyDo, hopLyDo] = useHoiLyDo(module.id);
  const [hoiThang, hopThang] = useHoiThang(module.chuc_nang?.chung_tu);   // K12: thắng deal phải hỏi lại
  const tai = useCallback(() => api.get(`/ban-ghi/${id}`).then((r) => { setD(r.data); return r.data; }).catch((e) => setLoi(loiCua(e))), [id]);
  useEffect(() => { setD(null); setLoi(''); setSuaTt(false); tai(); }, [tai]);
  useEffect(() => { const f = (e) => e.key === 'Escape' && dong(); window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f); }, [dong]);

  // chuyenDen = { b, ly }: lần chuyển giai đoạn — bị việc chặn (180) thì mở hộp việc chặn (240) thay vì báo lỗi
  async function goi(fn, chuyenDen) {
    setLoi(''); setTb(''); setDang(true);
    try { await fn(); await tai(); daDoi(); return true; } catch (e) {
      const m = loiCua(e);
      if (chuyenDen && m.includes('cần làm xong việc')) setChan(chuyenDen);
      else if (chuyenDen && m.startsWith(LOI_BAN_GIAO)) setBanGiao(chuyenDen.b);
      else if (chuyenDen && m.startsWith(LOI_BAN_GIAO_LD)) setBanGiaoLd(chuyenDen.b);
      else if (chuyenDen && m.startsWith(LOI_CONG) && coQ('ldvc.ghi_de_cong')) setGhiDe({ b: chuyenDen.b, ly: m, Hop: HopGhiDeCong });
      else if (chuyenDen && m.startsWith(LOI_NGHIEM_THU)) setGhiDe({ b: chuyenDen.b, ly: m, Hop: HopNghiemThu });   // 495: chặn mềm, ghi lý do
      else setLoi(m);
      return false;
    } finally { setDang(false); }
  }
  const sua = (body) => goi(() => api.patch(`/ban-ghi/${id}`, body));
  const viTriPl = (g) => PIPELINE.findIndex(([k]) => k === g?.nhom);
  // chuyển thật; xong thì khối Việc tải lại (vào giai đoạn mới có thể sinh việc theo bộ)
  const dayBuoc = async (b, ly, daDatHan) => {
    // 241: giai đoạn bắt đặt hạn (không tự đặt theo số ngày) mà thẻ chưa có hạn → hỏi hạn trước, Huỷ thì không chuyển
    if (!daDatHan && b.bat_han && !d?.han_chot && b.han_ngay == null) { setHopHan({ b, ly }); return false; }
    const ok = await goi(() => api.post(`/ban-ghi/${id}/chuyen-buoc`, { buoc_id: b.id, ly_do: ly }), { b, ly });
    if (ok) {
      setLanViec((x) => x + 1);
      if (b.tao_lich_hen && coHen) { setTab('phat_sinh'); setLanHen((x) => x + 1); }   // 241: giai đoạn "Tự mở tạo lịch hẹn"
    }
    return ok;
  };
  const datHanRoiChuyen = async (ngay, gio) => {
    try { await api.patch(`/ban-ghi/${id}`, { han_chot: ngay, han_gio: gio }); } catch (e) { return loiCua(e); }
    const { b, ly } = hopHan;
    setHopHan(null);
    dayBuoc(b, ly, true);
    return '';
  };
  const chuyen = async (b) => {
    let ly;
    const cu = module.buoc.find((g) => g.id === d?.buoc_id);
    // Lead → Deal / Khách (thẳng hoặc qua cột cờ): mở hộp chuyển — kiểm yêu cầu, tên Deal, khu vực, người phụ trách (QLCV1)
    if (cu?.nhom === 'lead' && [b.nhom, b.chuyen_sang].some((x) => x === 'deal' || x === 'khach')) { setSangDeal(b); return; }
    if (laThangDeal(cu, b) && !(await hoiThang(id, b.ten, d?.tieu_de))) return;
    if (b.loai === 'huy') { ly = await hoiLyDo(`Lý do chuyển sang "${b.ten}"`); if (!ly) return; }
    // trả thẻ về pipeline trước (Deal → Lead): bắt ghi lý do — hiện ở dòng thời gian cạnh lần chuyển
    else if (b.nhom && cu?.nhom && viTriPl(b) < viTriPl(cu)) { ly = await hoiLyDo(`Lý do trả thẻ về ${TEN_PIPELINE[b.nhom]} (giai đoạn "${b.ten}")`, true); if (!ly) return; }
    else if (canLyDoLui(module.ma, cu, b, d?.ket_thuc_luc)) { ly = await hoiLyDo(canLyDoLui(module.ma, cu, b, d?.ket_thuc_luc), true); if (!ly) return; }   // 486
    else if (b.thu_tu < cu?.thu_tu) { setHoiLui(b); return; }
    dayBuoc(b, ly);
  };
  const q = d?.quyen || {};
  const daXoa = !!d?.da_xoa_luc;   // 244: chỉ quản trị HST mở được (the_da_xoa) — banner + Khôi phục, không có vùng làm việc

  const dsBuoc = d ? buocCuaThe(module.buoc, d.buoc_id) : [];
  const ht = dsBuoc.find((g) => g.id === d?.buoc_id);
  // nút "Chuyển sang Deal" (bản vẽ 02): giai đoạn kế tiếp có cờ tự chuyển pipeline — bấm như bấm giai đoạn đó trên thanh
  const dich = ht && !ketThuc(ht) ? dsBuoc.slice(dsBuoc.indexOf(ht) + 1).find((g) => g.chuyen_sang && !ketThuc(g)) : null;
  const gioHan = d?.han_gio?.slice(0, 5) || null;   // 241: giờ của hạn chót (chi tiết trả "HH:MM:SS"); null = cả ngày
  // thẻ SX / LĐ có ngày lắp mà cột đang đứng chưa cài số ngày trước lắp: hạn chót là hạn cũ (cột trước / deal) → không đếm, không tô đỏ; dải mốc hạn báo rõ
  const hanCu = !!d?.ngay_lap && ['san_xuat', 'ldvc'].includes(module.ma) && module.buoc?.find((b) => b.id === d.buoc_id)?.so_ngay_truoc_lap == null;
  const conHan = d && !d.ket_thuc_luc && d.han_chot && !hanCu ? conNgay(d.han_chot, gioHan) : null;   // số ngày còn tới hạn thẻ; null = không đếm
  const { vao, truoc } = d ? lichSuBuoc(d, dsBuoc, ht) : { vao: {} };
  // hạn của giai đoạn đang đứng = ngày vào giai đoạn + số ngày cài ở Cài đặt → Hạn xử lý (054)
  const hanBuoc = d && !d.ket_thuc_luc && ht?.han_ngay != null && vao[ht.id] ? congNgay(vao[ht.id], ht.han_ngay) : null;
  // tiến trình chỉ của pipeline thẻ đang ở (Lead / Deal / Khách); giai đoạn thua / huỷ thành nút ở hàng thao tác
  const dsNhom = ht?.nhom ? dsBuoc.filter((g) => g.nhom === ht.nhom) : dsBuoc;
  const buocTt = dsNhom.filter((g) => g.loai !== 'huy');
  const buocHuy = dsNhom.filter((g) => g.loai === 'huy' && g.id !== d?.buoc_id);
  // "Trả về Lead / Deal" (QLCV1): về giai đoạn của pipeline trước mà thẻ vào gần nhất, không dò được thì giai đoạn cuối (không cờ chuyển) của pipeline đó
  const plTruoc = ht?.nhom && viTriPl(ht) > 0 ? PIPELINE[viTriPl(ht) - 1][0] : null;
  const veTruoc = (() => {
    if (!plTruoc || ketThuc(ht) || !ht.cho_tra_ve) return null;   // 241: chỉ giai đoạn bật "Cho trả về"
    const ds = dsBuoc.filter((g) => g.nhom === plTruoc && !ketThuc(g));
    return ds.filter((g) => vao[g.id]).sort((x, y) => new Date(vao[y.id]) - new Date(vao[x.id]))[0]
      || ds.filter((g) => !g.chuyen_sang).at(-1) || null;
  })();
  const coHen = !!dsModCt?.some((m) => m.ma === 'su_kien') && module.ma !== 'su_kien' && d && coQuyen('su_kien.tao', d.cong_ty_id);
  useEffect(() => { if (henCho && coHen) { setHenCho(false); setTab('phat_sinh'); setLanHen((x) => x + 1); } }, [henCho, coHen]);
  const daMoSang = useRef(false);
  useEffect(() => {
    if (!sangCho || daMoSang.current || !d) return;
    daMoSang.current = true; const g = module.buoc.find((x) => x.id === sangCho); if (g) setSangDeal(g);
  }, [sangCho, d, module.buoc]);
  // thẻ thua / huỷ: "Mở lại" về giai đoạn thẻ đứng ngay trước đó (không dò ra được thì không có nút — vẫn bấm được giai đoạn trên thanh)
  const veLai = ht?.loai === 'huy' && q.chuyen_buoc && truoc && !ketThuc(truoc) ? truoc : null;

  const soBl = d?.dong_thoi_gian.filter((x) => x.loai === 'binh_luan').length;
  // tab Hội thoại chỉ hiện khi khách của thẻ đã nối kênh hoặc thẻ đã có tin nhắn (panel vẫn gắn ẩn để đếm tin)
  const coHoiThoai = !!module.chuc_nang?.hoi_thoai && (khach?.kenh?.length > 0 || soTin !== 0);
  const lenhSx = ['san_xuat', 'ldvc'].includes(module.ma);   // thẻ nhận lệnh từ kế hoạch deal: có dải mốc hạn
  // tab như chi tiết lead / deal QLCV1 (bỏ tab Bán hàng — dòng hàng / chứng từ của thẻ nằm trong Thông tin, khối TomTatBaoGia): Công việc · Phát sinh · Tài liệu · Facebook / Zalo OA · Thành viên · Bình luận · Lịch sử
  const kenh = (khach?.kenh || []).map((c) => c.kenh);
  const tenKenh = kenh.length === 1 && kenh[0] === 'facebook' ? 'Facebook' : kenh.length === 1 && kenh[0] === 'zalo' ? 'Zalo OA' : 'Hội thoại';
  const soThay = d ? d.dong_thoi_gian.length - soBl : 0;
  const dsTab = [['thong_tin', 'Thông tin', Info, 'lg:hidden'],
    module.chuc_nang?.viec && ['cong_viec', 'Công việc', ListChecks],
    ['phat_sinh', 'Phát sinh', Handshake],
    module.chuc_nang?.tep && ['tai_lieu', 'Tài liệu', Paperclip],
    module.ma === 'crm' && module.chuc_nang?.chung_tu && ['thu_mua', 'Thu mua', ShoppingCart],   // 299: cần mua từ báo giá
    coHoiThoai && ['hoi_thoai', tenKenh, MessagesSquare],
    ['thanh_vien', `Thành viên (${(d?.phu_trach_id ? 1 : 0) + (d?.nguoi || []).length})`, Users],
    // 243: số bình luận người khác viết mà mình chưa xem
    ['binh_luan', `Bình luận${soBl ? ` (${soBl})` : ''}${d?.binh_luan_chua_doc ? ` · ${d.binh_luan_chua_doc} mới` : ''}`, MessageSquare],
    ['lich_su', `Lịch sử${soThay ? ` (${soThay})` : ''}`, History],
    ['quy_trinh', 'Quy trình & KPI', Workflow]].filter(Boolean);
  const macDinh = dsTab[1][0];   // tab làm việc đầu tiên
  // tab đang nhớ có thể không còn (đổi thẻ / đổi quyền xem tiền) → về mặc định
  const tabHien = dsTab.some(([k]) => k === tab) ? tab : macDinh;
  // 'thong_tin' chỉ là tab ở điện thoại; từ lg cột trái luôn hiện nên cột phải rơi về panel mặc định
  const an = (k) => ({ hidden: tabHien !== k && !(tabHien === 'thong_tin' && k === macDinh),
    className: clsx('space-y-5', tabHien === 'thong_tin' && 'max-lg:hidden') });
  const chuaCo = (t) => <span className="font-normal text-slate-500">{t}</span>;

  return (
    <div className="fixed inset-0 z-40 flex justify-end" role="dialog" aria-modal="true" aria-label="Chi tiết bản ghi">
      <div className="hien-mo absolute inset-0 bg-navy-900/40 backdrop-blur-[2px]" onClick={dong} />
      <div className="truot-phai relative flex h-full w-full max-w-6xl flex-col min-[1600px]:max-w-[1500px] bg-slate-50 shadow-2xl">
        {/* đầu ngăn (bản vẽ 02): đường dẫn · tiêu đề · chip trạng thái; nút chuyển pipeline + đóng bên phải */}
        <span className="h-1 shrink-0 bg-gradient-to-r from-accent-600 via-cham-500 to-dao-500" aria-hidden />
        {/* điện thoại: cụm nút (Thao tác, ghim, X) lên hàng đầu, tiêu đề xuống hàng dưới đủ rộng — trước bị ép còn ~100px */}
        <header className="flex items-start gap-3 border-b border-slate-200 bg-white px-5 py-4 max-sm:flex-wrap sm:px-6">
          <div className="min-w-0 flex-1 max-sm:order-last max-sm:basis-full">
            <nav aria-label="Vị trí" className="flex flex-wrap items-center gap-1.5 text-[12.5px] text-slate-500">
              <span>{module.ten}</span>
              {ht?.nhom && <><span aria-hidden>›</span><span>{TEN_PIPELINE[ht.nhom]}</span></>}
              <span aria-hidden>›</span><span className="so font-medium text-accent-600">#{d?.so}</span>
              <DangTuongTac ds={khac} className="ml-1" />
            </nav>
            {!d ? <div className="mt-1 h-8 w-64 animate-pulse rounded bg-slate-100" /> : suaTen ? (
              <form onSubmit={async (e) => { e.preventDefault(); if (await sua({ tieu_de: e.target.t.value })) setSuaTen(false); }} className="mt-1 flex gap-2">
                <input name="t" autoFocus defaultValue={d.tieu_de} maxLength={300} className="o-nhap !h-9 font-semibold" aria-label="Tiêu đề" />
                <button className="nut nut-chinh !h-9">Lưu</button><button type="button" onClick={() => setSuaTen(false)} className="nut nut-phu !h-9">Huỷ</button></form>
            ) : (
              <h2 className="mt-1 flex items-start gap-2 text-xl font-bold leading-7 tracking-[-0.02em] sm:text-2xl sm:leading-8">{d.tieu_de}
                {q.sua && <button onClick={() => setSuaTen(true)} className="cham-rong relative mt-0.5 shrink-0 rounded p-1 text-slate-400 hover:bg-slate-100" aria-label="Sửa tiêu đề"><Pencil className="size-4" /></button>}</h2>
            )}
            {d && (
              <div className="mt-2 flex flex-wrap items-center gap-1.5">
                {ht && <Nhan mau={ht.loai === 'thang' ? 'xanh' : ht.loai === 'huy' ? 'do' : 'lam'}>{ht.ten}</Nhan>}
                {d.uu_tien === 'cao' && !d.ket_thuc_luc && <Nhan mau="do"><Flag className="mr-1 inline size-3" aria-hidden />Ưu tiên cao</Nhan>}
                {d.ket_thuc_luc && <Nhan mau="xam">Kết thúc {ngayVN(d.ket_thuc_luc.slice(0, 10))}</Nhan>}
              </div>
            )}
            {d && (d.ly_do_ket_thuc || veLai) && (
              <p className="mt-1.5 flex flex-wrap items-center gap-x-2 text-[13px] text-slate-600">
                {d.ly_do_ket_thuc && <span><span className="font-semibold">Lý do {ht?.loai === 'huy' ? 'thua / huỷ' : 'kết thúc'}:</span> {d.ly_do_ket_thuc}</span>}
                {veLai && <button type="button" onClick={() => setHoiMoLai(true)} disabled={dang} className={NUT_CHU} title={`Đưa thẻ về lại giai đoạn "${veLai.ten}"`}>
                  <RotateCcw className="mr-1 size-4" aria-hidden />Mở lại</button>}
              </p>)}
          </div>
          {dang && <Loader2 className="mt-2 size-5 animate-spin text-accent-600" aria-hidden />}
          {/* thao tác của thẻ (đầu chi tiết lead / deal QLCV1) gom vào một nút tròn — rê chuột để xoè vòng cung xuống dưới */}
          {d && !daXoa &&
                  <MenuTron tat={dang} nut={[
                    dich && q.chuyen_buoc && { k: 'sang', ten: `Sang ${TEN_PIPELINE[dich.chuyen_sang]}`, Icon: ArrowRight, kieu: 'chinh', bam: () => chuyen(dich),
                      goiY: `Chuyển sang giai đoạn "${dich.ten}" — thẻ tự sang pipeline ${TEN_PIPELINE[dich.chuyen_sang]}` },
                    veTruoc && q.chuyen_buoc && { k: 've', ten: `Trả về ${TEN_PIPELINE[plTruoc]}`, Icon: RotateCcw, bam: () => chuyen(veTruoc),
                      goiY: `Về giai đoạn "${veTruoc.ten}" của ${TEN_PIPELINE[plTruoc]} — phải ghi lý do` },
                    q.thanh_vien && { k: 'giao', ten: 'Đổi phụ trách', Icon: UserRoundCog, bam: () => setHopGiao(true), goiY: 'Chuyển người phụ trách và khu vực của thẻ' },
                    coHen && { k: 'appointment', ten: 'Lịch hẹn', Icon: CalendarPlus, bam: () => { setTab('phat_sinh'); setLanHen((x) => x + 1); },
                      goiY: 'Tạo lịch hẹn (khảo sát, lắp đặt, gặp khách) gắn với thẻ' },
                    module.chuc_nang?.chung_tu && q.sua && q.xem_tien && { k: 'excel', ten: 'Báo giá Excel', Icon: FileSpreadsheet, bam: () => setHopTt('excel'),
                      goiY: 'Nhập dòng hàng từ file Excel báo giá, lưu file gốc vào Tài liệu' },
                    // 270: mọi deal / khách CRM — như QLCV1 "Kế hoạch SX & VC/LĐ" (hệ sinh thái chưa có xưởng thì hộp báo)
                    // docs/22 mục 1a: Dự án bao trùm phần sau CRM — từ deal / khách mở thẳng trang dự án (sản xuất, giao lắp, vật tư, tiền)
                    module.ma === 'crm' && ['deal', 'khach'].includes(ht?.nhom) && { k: 'du_an', ten: 'Mở dự án', Icon: Briefcase, bam: () => dieuHuong(`/projects/${id}`),
                      goiY: 'Trang dự án của đơn này: sản xuất, giao lắp, vật tư, tiền' },
                    module.ma === 'crm' && coQ('crm.ban_giao') && ['deal', 'khach'].includes(ht?.nhom) && { k: 'ke_hoach', ten: 'Kế hoạch SX & VC/LĐ', Icon: Factory, bam: () => setHopTt('ke_hoach'), goiY: 'Xưởng sản xuất, ngày lắp, lịch lùi theo cột xưởng, đơn vị lắp đặt' },
                    module.ma === 'crm' && coQ('crm.ban_giao') && ['deal', 'khach'].includes(ht?.nhom) && { k: 'phat_sinh_deal', ten: 'Đơn phát sinh', Icon: FilePlus2, bam: () => setHopTt('phat_sinh'),
                      goiY: 'Thẻ Sản xuất mới cùng xưởng của deal (làm thêm, bổ sung), không tạo deal mới' },   // 296
                    // 274: như QLCV1 ProductionDetail — đơn phát sinh cùng xưởng, tách một phần đơn sang xưởng khác
                    module.ma === 'san_xuat' && coQ('san_xuat.dat_xuong') && ht?.loai !== 'huy' && { k: 'phat_sinh_sx', ten: 'Đơn phát sinh', Icon: FilePlus2, bam: () => setHopTt('phat_sinh'),
                      goiY: 'Tạo thẻ Sản xuất mới cùng xưởng, giữ khách và ngày lắp, không tạo deal' },
                    module.ma === 'san_xuat' && coQ('san_xuat.dat_xuong') && ht?.loai !== 'huy' && { k: 'xuong_khac', ten: 'Đặt xưởng khác', Icon: Factory, bam: () => setHopTt('xuong_khac'),
                      goiY: 'Chuyển một phần hạng mục sang xưởng khác (thẻ Sản xuất mới ở công ty đó)' },
                    q.thanh_vien && { k: 'cong_ty', ten: 'Chuyển công ty', Icon: Building2, bam: () => setHopTt('cong_ty'), goiY: 'Chuyển thẻ sang công ty khác (khu vực, người phụ trách, lý do)' },
                    ...(q.chuyen_buoc ? buocHuy.map((g) => ({ k: g.id, ten: g.ten, Icon: XCircle, kieu: 'do', bam: () => chuyen(g), goiY: `Kết thúc thẻ ở "${g.ten}" — phải ghi lý do` })) : []),
                    q.chot && { k: 'xoa', ten: 'Xoá thẻ', Icon: Trash2, kieu: 'do', bam: () => setHopTt('xoa'), goiY: 'Xoá thẻ kèm lý do, có thể chặn SĐT khách' },
                  ].filter(Boolean)} />}
          {d && onGhim && <NutGhim ghim={ghim} onClick={() => onGhim(!ghim)} className="mt-0.5 !size-9" />}
          <button onClick={dong} className="rounded-lg p-2 text-slate-500 hover:bg-slate-100" aria-label="Đóng"><X className="size-5" /></button>
        </header>

        {/* lg trở lên: dải giai đoạn, rồi hai cột cuộn riêng (thông tin để xem 320px | vùng làm việc theo tab); nhỏ hơn: cuộn một cột, thông tin là một tab */}
        <div className="flex min-h-0 flex-1 flex-col overflow-y-auto lg:overflow-hidden">
          {daXoa && (
            <div role="status" className="m-5 rounded-xl border border-rose-200 bg-rose-50 p-4 text-[13px] text-rose-800 sm:m-6">
              <p className="flex items-center gap-2 font-semibold"><Trash2 className="size-4" aria-hidden />Đã xoá <span className="so">{luc(d.da_xoa_luc)}</span>{d.da_xoa_boi_ten && ` · ${d.da_xoa_boi_ten}`}</p>
              {d.ly_do_xoa && <p className="mt-1"><span className="font-semibold">Lý do:</span> {d.ly_do_xoa}</p>}
              <p className="mt-1 text-rose-700">Thẻ bị ẩn khỏi Kanban, danh sách, tìm kiếm và báo cáo. SĐT đã chặn khi xoá (nếu có) bỏ ở Cài đặt CRM › Số chặn.</p>
              {d.quyen?.khoi_phuc && <button type="button" onClick={() => goi(() => api.post(`/ban-ghi/${id}/khoi-phuc`))} disabled={dang} className="nut nut-phu mt-3">
                <RotateCcw className="size-4" aria-hidden />Khôi phục thẻ</button>}
            </div>)}
          {d && !daXoa && (
            <div className="shrink-0 space-y-3 border-b border-slate-200 bg-white px-5 py-3 sm:px-6">
              {/* tiến trình nằm riêng một hàng, rộng hết ngăn; hạn giai đoạn / hạn thẻ ở dòng tiêu đề của nó */}
              <div className="rounded-2xl border border-accent-100 bg-gradient-to-br from-accent-50/80 via-white to-white px-3 pb-2 pt-3">
                <div className="mb-2 flex flex-wrap items-center gap-2 px-1">
                  <span className="text-[13px] font-semibold text-slate-700">Tiến trình {ht?.nhom ? TEN_PIPELINE[ht.nhom] : ''}</span>
                  {ht?.loai === 'huy' && <Nhan mau="do">Đã dừng ở "{ht.ten}"</Nhan>}
                  <span className="ml-auto flex flex-wrap gap-1.5">
                    {hanBuoc && <ChipHan nhan="Hạn giai đoạn" ngay={hanBuoc} dem title={`Vào "${ht.ten}" ${ngayCuaLuc(vao[ht.id])}, hạn xử lý ${ht.han_ngay} ngày`} />}
                    {d.han_chot && !lenhSx && <ChipHan nhan="Hạn thẻ" ngay={d.han_chot} gio={gioHan} dem={conHan != null} />}
                  </span>
                </div>
                <ThanhTienTrinh buoc={buocTt} hienTai={d.buoc_id} duoc={q.chuyen_buoc && !dang} chuyen={chuyen} vao={vao} />
              </div>
              {/* thẻ Sản xuất / Lắp đặt: hạn thẻ nằm trong dải mốc (hạn cột → xưởng xong → lấy hàng → lắp) */}
              {lenhSx && <DaiMocHan the={d} module={module} />}
              {lenhSx && <DaiTiepNhan the={d} duocSua={!!q.sua} xong={() => { tai(); daDoi(); }} className={clsx('mt-3', !gonTt && 'lg:hidden')} />}
              {module.ma === 'crm' && <DaiDoiCongTy key={d.cong_ty_id} id={id} xong={() => { setLanViec((x) => x + 1); tai(); daDoi(); }} />}
            </div>
          )}
          {loi && <div className="px-5 pt-3 sm:px-6 lg:pb-3"><BaoLoi>{loi}</BaoLoi></div>}
          {tb && <div className="px-5 pt-3 sm:px-6 lg:pb-3"><p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p></div>}
          {d && !daXoa && (
            <div className={clsx('grid grid-cols-[minmax(0,1fr)] gap-5 p-5 sm:p-6 lg:min-h-0 lg:flex-1 lg:grid-rows-[minmax(0,1fr)] lg:gap-0 lg:p-0 lg:transition-[grid-template-columns] lg:duration-300', gonTt ? 'lg:grid-cols-[104px_minmax(0,1fr)]' : 'lg:grid-cols-[320px_minmax(0,1fr)]')}>
              {/* cột trái: thông tin để xem — không thẻ con, dạng chữ, bấm Sửa mới thành ô nhập. Dưới lg là tab "Thông tin" (một thẻ trắng dưới thanh tab) */}
              {gonTt && (
                <nav aria-label="Thông tin cơ bản của thẻ" className="hidden min-w-0 flex-col items-center gap-3 border-r border-slate-200 bg-white py-4 lg:flex">
                  <button type="button" onClick={doiGonTt} aria-expanded={false} aria-label="Mở rộng cột thông tin" title="Mở rộng cột thông tin"
                    className="flex size-9 items-center justify-center rounded-lg text-slate-500 hover:bg-slate-100 hover:text-slate-800"><PanelLeftOpen className="size-5" aria-hidden /></button>
                  {[
                    khach?.ten && { k: 'khach', nhan: 'Khách', giaTri: khach.ten, hienTen: true, mau: 'text-accent-700', to: khach.id && `/modules/${module.ma}/customers/${khach.id}`, goiY: 'Mở hồ sơ khách',
                      o: <span className="flex size-10 items-center justify-center rounded-full bg-accent-50 text-[13px] font-bold text-accent-700 ring-1 ring-accent-100">{chuCaiDau(khach.ten)}</span> },
                    khach?.sdt && { k: 'sdt', nhan: 'Gọi', giaTri: khach.sdt, href: `tel:${khach.sdt.replace(/\s/g, '')}`, mau: 'text-ngoc-600', goiY: `Gọi ${khach.sdt}`,
                      o: <span className="flex size-10 items-center justify-center rounded-full bg-ngoc-50 text-ngoc-600 ring-1 ring-teal-100"><Phone className="size-4" aria-hidden /></span> },
                    // đổi người phụ trách: ô chọn trong suốt phủ lên mục — bấm là ra danh sách người
                    { k: 'phu_trach', nhan: 'Phụ trách', giaTri: d.phu_trach || 'Chưa giao', hienTen: true, goiY: q.thanh_vien ? 'Bấm để đổi người phụ trách' : undefined,   // 549: đổi phụ trách = quyền quản lý thành viên
                      chon: q.thanh_vien && (
                        <select value={d.phu_trach_id || ''} disabled={dang} onChange={(e) => sua({ phu_trach_id: e.target.value || null })}
                          aria-label="Đổi người phụ trách" className="absolute inset-0 cursor-pointer opacity-0">
                          <option value="">— Chưa giao —</option>
                          {!nguoiDs.some((n) => n.id === d.phu_trach_id) && d.phu_trach_id && <option value={d.phu_trach_id}>{d.phu_trach}</option>}
                          {nguoiDs.map((n) => <option key={n.id} value={n.id}>{tenKemVai(n)}</option>)}</select>),
                      o: d.phu_trach ? <span className="flex size-10 items-center justify-center rounded-full bg-slate-100 text-[13px] font-bold text-slate-700 ring-1 ring-slate-200">{chuCaiDau(d.phu_trach)}</span>
                        : <span className="flex size-10 items-center justify-center rounded-full border-2 border-dashed border-amber-300 text-amber-600"><Users className="size-4" aria-hidden /></span> },
                    // hạn chót: bấm mở lịch chọn ngày + giờ (input datetime-local ẩn + showPicker); nhãn "28/11 17:30"
                    (d.han_chot || q.sua) && { k: 'han', nhan: d.han_chot ? 'Hạn chót' : 'Đặt hạn', giaTri: d.han_chot ? chuHanThe(d.han_chot, gioHan, true) : 'Chưa đặt', hienTen: !!d.han_chot,
                      mau: conHan < 0 ? 'text-rose-600' : conHan != null && conHan <= 3 ? 'text-amber-600' : undefined,
                      goiY: [d.han_chot && conHan != null && demNguoc(d.han_chot, gioHan), q.sua && 'Bấm để chọn hạn chót'].filter(Boolean).join(' — ') || undefined,
                      bam: q.sua && (() => { try { oNgayNhanh.current?.showPicker(); } catch { oNgayNhanh.current?.focus(); } }),
                      // giờ 00:00 coi là "cả ngày" (datetime-local luôn bắt có giờ); bỏ giờ / bỏ hạn ở mục Thông tin
                      chon: q.sua && <input ref={oNgayNhanh} type="datetime-local" tabIndex={-1} aria-hidden value={d.han_chot ? `${d.han_chot}T${gioHan || '00:00'}` : ''}
                        className="pointer-events-none absolute inset-x-0 bottom-0 h-0 w-full opacity-0"
                        onChange={(e) => { const [n, g] = e.target.value ? e.target.value.split('T') : [null, null]; const gio = g && g.slice(0, 5) !== '00:00' ? g.slice(0, 5) : null;
                          if (hoiLyDoHan && d.han_chot && n !== d.han_chot) setGiaHan({ han_chot: n, han_gio: gio }); else if (n !== d.han_chot || gio !== gioHan) sua({ han_chot: n, han_gio: gio }); }} />,
                      o: d.han_chot ? <span className={clsx('so flex size-10 items-center justify-center rounded-full text-[11px] font-bold ring-1', conHan < 0 ? 'bg-rose-50 text-rose-700 ring-rose-100' : conHan != null && conHan <= 3 ? 'bg-amber-50 text-amber-700 ring-amber-100' : 'bg-slate-50 text-slate-600 ring-slate-200')}>{ngayVN(d.han_chot).slice(0, 5)}</span>
                        : <span className="flex size-10 items-center justify-center rounded-full border-2 border-dashed border-slate-300 text-slate-500"><AlarmClock className="size-4" aria-hidden /></span> },
                    // giá trị: bấm mở ô nhập nhỏ cạnh dải
                    q.xem_tien && { k: 'gia_tri', nhan: 'Giá trị', giaTri: d.gia_tri != null ? tien(d.gia_tri) : 'Chưa nhập', mau: 'text-accent-700', goiY: q.sua ? 'Bấm để nhập giá trị' : undefined,
                      bam: q.sua && (() => setONhanh(oNhanh === 'gia_tri' ? null : 'gia_tri')),
                      chon: oNhanh === 'gia_tri' && (
                        <span className="absolute left-full top-0 z-20 ml-2 w-56 rounded-xl border border-slate-200 bg-white p-2.5 text-left shadow-[0_12px_30px_-12px_rgba(15,23,42,.35)]"
                          onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setONhanh(null); } }}>
                          <span className="nhan-truong">Giá trị dự kiến (đ)</span>
                          <input type="number" min="0" step="1000" autoFocus defaultValue={d.gia_tri ?? ''} className="o-nhap so !h-9 text-[13px]"
                            onKeyDown={(e) => { if (e.key === 'Enter') e.currentTarget.blur(); }}
                            onBlur={(e) => { const v = e.target.value === '' ? null : Number(e.target.value); setONhanh(null); if (v !== (d.gia_tri == null ? null : Number(d.gia_tri))) sua({ gia_tri: v }); }} />
                          <span className="mt-1 block text-[11px] text-slate-500">Enter để lưu, Esc để thôi</span>
                        </span>),
                      o: d.gia_tri != null ? <span className="so flex size-10 items-center justify-center rounded-full bg-accent-50 text-[11px] font-bold text-accent-700 ring-1 ring-accent-100">{tienGon(d.gia_tri)}</span>
                        : <span className="flex size-10 items-center justify-center rounded-full border-2 border-dashed border-slate-300 text-[13px] font-bold text-slate-500">₫</span> },
                    // ưu tiên: bấm đổi Thường ⇄ Cao
                    !d.ket_thuc_luc && { k: 'uu_tien', nhan: 'Ưu tiên', giaTri: UU_TIEN[d.uu_tien]?.[0] || d.uu_tien, mau: d.uu_tien === 'cao' ? 'text-rose-600' : undefined,
                      goiY: q.sua ? `Bấm để đổi sang ${d.uu_tien === 'cao' ? 'Thường' : 'Cao'}` : undefined,
                      bam: q.sua && (() => sua({ uu_tien: d.uu_tien === 'cao' ? 'thuong' : 'cao' })),
                      o: <span className={clsx('flex size-10 items-center justify-center rounded-full ring-1', d.uu_tien === 'cao' ? 'bg-rose-50 text-rose-600 ring-rose-100' : 'bg-slate-50 text-slate-400 ring-slate-200')}><Flag className="size-4" aria-hidden /></span> },
                  ].filter(Boolean).map((x) => {
                    // tên khách / người phụ trách hiện thẳng dưới nhãn (tối đa 2 dòng); mục khác chỉ nhãn, giá trị đầy đủ ở title
                    const noi = <>{x.o}<span className={clsx('max-w-full truncate px-1 text-[10px] font-bold uppercase tracking-wide', x.mau || 'text-slate-500')}>{x.nhan}</span>
                      {x.hienTen ? <span className="line-clamp-2 w-full break-words px-1.5 text-center text-[12px] font-semibold leading-tight text-slate-800">{x.giaTri}</span>
                        : <span className="sr-only">: {x.giaTri}</span>}</>;
                    const lop = clsx('relative flex w-full flex-col items-center gap-1 rounded-lg py-1.5 transition',
                      (x.href || x.to || x.bam || x.chon) && !dang && 'cursor-pointer hover:bg-slate-50 [&>span:first-child]:transition [&:hover>span:first-child]:scale-105');
                    const tieuDe = `${x.nhan}: ${x.giaTri}${x.goiY ? ` — ${x.goiY}` : ''}`;
                    if (x.href) return <a key={x.k} href={x.href} title={tieuDe} className={lop}>{noi}</a>;
                    if (x.to) return <Link key={x.k} to={x.to} title={tieuDe} className={lop}>{noi}</Link>;
                    if (x.bam) return <div key={x.k} className="relative w-full"><button type="button" onClick={x.bam} disabled={dang} title={tieuDe} className={lop}>{noi}</button>{x.chon}</div>;
                    return <div key={x.k} title={tieuDe} className={lop}>{noi}{x.chon}</div>;
                  })}
                </nav>)}
              <aside className={clsx(tabHien !== 'thong_tin' && 'max-lg:hidden', gonTt && 'lg:hidden',
                'min-w-0 divide-y divide-slate-100 rounded-xl border border-slate-200 bg-white px-4 *:py-4 max-lg:order-last lg:overflow-y-auto lg:rounded-none lg:border-0 lg:border-r lg:px-5')}>
                {module.chuc_nang?.doi_tac && <KhoiKhach id={id} moduleId={module.id} duocSua={q.sua} lanTai={d.cap_nhat_luc} onKhach={setKhach} />}
                <div>
                  <div className="flex items-center justify-between gap-2">
                    <h3 className={TIEU_DE_NHO}><OBieuTuong Icon={Info} mau="cham" />Thông tin</h3>
                    {q.sua && <button type="button" onClick={(e) => { roiO(e); setSuaTt(!suaTt); }} className={NUT_CHU}>{suaTt ? 'Xong' : 'Sửa'}</button>}
                  </div>
                  {suaTt && q.sua ? (
                    <fieldset disabled={!q.sua || dang} className="mt-2 grid gap-3">
                      <label className="block"><span className="nhan-truong">Người phụ trách</span>
                        <select value={d.phu_trach_id || ''} onChange={(e) => sua({ phu_trach_id: e.target.value || null })} disabled={!q.thanh_vien} className="o-nhap">
                          <option value="">— Chưa giao —</option>
                          {!nguoiDs.some((n) => n.id === d.phu_trach_id) && d.phu_trach_id && <option value={d.phu_trach_id}>{d.phu_trach}</option>}
                          {nguoiDs.map((n) => <option key={n.id} value={n.id}>{tenKemVai(n)}</option>)}</select></label>
                      {khuVucDs.length > 0 && <label className="block"><span className="nhan-truong">Khu vực</span>
                        <select value={d.khu_vuc_id || ''} onChange={(e) => sua({ khu_vuc_id: e.target.value || null })} className="o-nhap">
                          <option value="">— Chưa gán —</option>
                          {khuVucDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select>
                        {module.pipeline?.length > 1 && <span className="mt-1 block text-xs text-slate-500">Khu vực có pipeline riêng thì thẻ sang pipeline đó, về giai đoạn tương ứng.</span>}</label>}
                      <div className="grid grid-cols-[minmax(0,1fr)_7rem] gap-2">
                        <label className="block"><span className="nhan-truong">Hạn chót</span>
                          <ONgay value={d.han_chot || ''} onChange={(e) => { const n = e.target.value || null; if (n === d.han_chot) return;
                            if (hoiLyDoHan && d.han_chot) setGiaHan({ han_chot: n }); else sua({ han_chot: n }); }} className="o-nhap" /></label>
                        <label className="block"><span className="nhan-truong">Giờ</span>
                          <input type="time" defaultValue={gioHan || ''} key={`${d.han_chot}-${gioHan}`} disabled={!d.han_chot} className="o-nhap so"
                            title={d.han_chot ? 'Bỏ trống = cả ngày' : 'Đặt ngày hạn trước'}
                            onBlur={(e) => (e.target.value || null) !== gioHan && sua({ han_gio: e.target.value || null })} /></label>
                      </div>
                      <label className="block"><span className="nhan-truong">Ưu tiên</span>
                        <select value={d.uu_tien} onChange={(e) => sua({ uu_tien: e.target.value })} className="o-nhap">
                          {Object.entries(UU_TIEN).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}</select></label>
                      {q.xem_tien && <label className="block"><span className="nhan-truong">{module.ma === 'ldvc' ? 'Phí vận chuyển – lắp đặt (đ)' : 'Giá trị dự kiến (đ)'}</span>
                        <input type="number" min="0" step="1000" defaultValue={d.gia_tri ?? ''} key={d.gia_tri} className="o-nhap so"
                          onBlur={(e) => { const v = e.target.value === '' ? null : Number(e.target.value); if (v !== (d.gia_tri == null ? null : Number(d.gia_tri))) sua({ gia_tri: v }); }} />
                        {d.gia_tri != null && <span className="mt-1 block text-xs text-slate-500">{tien(d.gia_tri)} · chỉ người có quyền "Xem giá trị tiền" thấy, mỗi lần mở được ghi nhật ký</span>}</label>}
                      <label className="block"><span className="nhan-truong">Mô tả</span>
                        <textarea rows={4} defaultValue={d.mo_ta || ''} key={d.mo_ta} maxLength={5000} className="o-nhap !h-auto py-2"
                          onBlur={(e) => (e.target.value.trim() || null) !== d.mo_ta && sua({ mo_ta: e.target.value.trim() || null })} /></label>
                    </fieldset>
                  ) : (
                    <dl className="mt-1">
                      <DongXem nhan="Phụ trách">{d.phu_trach || chuaCo('Chưa giao')}</DongXem>
                      <DongXem nhan="Khu vực">{khuVucDs.find((k) => k.id === d.khu_vuc_id)?.ten}</DongXem>
                      <DongXem nhan="Hạn chót">{d.han_chot
                        ? <span className={clsx('so', conHan < 0 && 'text-rose-700', conHan === 0 && 'text-amber-700')}>{chuHanThe(d.han_chot, gioHan)}{conHan != null && ` · ${demNguoc(d.han_chot, gioHan)}`}
                          {hanCu && <span className="font-normal text-slate-500" title="Cột này chưa cài số ngày trước lắp nên chưa có hạn theo kế hoạch. Đây là hạn thẻ đang giữ (đặt tay hoặc từ cột trước), không đếm ngược."> · hạn riêng của thẻ</span>}</span>
                        : chuaCo('Chưa đặt')}</DongXem>
                      <DongXem nhan="Ưu tiên">{UU_TIEN[d.uu_tien]?.[0]}</DongXem>
                      {q.xem_tien && <DongXem nhan={module.ma === 'ldvc' ? 'Phí VC – LĐ' : 'Giá trị'}>{d.gia_tri != null ? <span className="so">{tien(d.gia_tri)}</span> : chuaCo('Chưa nhập')}</DongXem>}
                      <DongXem nhan="Mô tả">{d.mo_ta && <span className="whitespace-pre-wrap font-normal">{d.mo_ta}</span>}</DongXem>
                    </dl>
                  )}
                </div>
                <KhoiSanXuat the={d} module={module} duocSua={!!q.sua} banGiao={coQ('crm.ban_giao')} keHoach={coQ('san_xuat.ke_hoach')} tenKhach={khach?.ten} xong={() => { tai(); daDoi(); }} />
                {module.ma === 'crm' && ['deal', 'khach'].includes(ht?.nhom) && <HanChotKhach deal={id} duocSua={!!q.sua} />}
                <KhoiTruong id={id} module={module} giaTri={d.truong} duocSua={q.sua && !dang} goi={goi} />
                {/* dòng hàng + báo giá / đơn / hoá đơn của thẻ (bảng đầy đủ mở trong hộp lớn) */}
                {module.chuc_nang?.chung_tu && q.xem_tien && <TomTatBaoGia key={d.cong_ty_id} the={d} xong={tai} />}
                <p className="text-xs text-slate-500">Tạo bởi {d.nguoi_tao_ten || '—'} · <span className="so">{luc(d.tao_luc)}</span>{d.ket_thuc_luc && <> · Kết thúc <span className="so">{ngayVN(d.ket_thuc_luc.slice(0, 10))}</span></>}</p>
              </aside>

              {/* cột phải: vùng làm việc theo tab; panel của tab ẩn vẫn gắn (hidden) để không mất chữ đang gõ.
                  Dưới lg là "contents": thanh tab thành ô lưới nên dính suốt cả khi xem tab Thông tin (aside nằm ngoài section) */}
              <section className="min-w-0 max-lg:contents lg:space-y-5 lg:overflow-y-auto lg:px-6 lg:pb-6">
                <div className="sticky top-0 z-10 -mx-1 flex items-center gap-2 bg-slate-50 px-1 py-2 lg:pt-4">
                  {!gonTt && <button type="button" onClick={doiGonTt} aria-expanded aria-label="Thu gọn cột thông tin" title="Thu gọn cột thông tin — chỉ giữ thông tin cơ bản"
                    className="hidden size-9 shrink-0 items-center justify-center rounded-lg text-slate-500 hover:bg-slate-100 hover:text-slate-800 lg:flex">
                    <PanelLeftClose className="size-5" aria-hidden /></button>}
                  {/* điện thoại: xuống dòng thay cuộn ngang — 10 tab mà chỉ thấy 3 thì người dùng không biết còn tab */}
                  <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1 flex-wrap" role="tablist" aria-label="Phần của thẻ">
                    {dsTab.map(([k, t, Icon, lop]) => (
                      <button key={k} role="tab" aria-selected={tabHien === k} onClick={() => setTab(k)}
                        className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3 py-2 text-[13px] font-semibold transition', lop, tabHien === k ? 'bg-navy-900 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
                        <Icon className="size-4" aria-hidden />{t}</button>))}
                  </div>
                </div>
                {module.ma === 'marketing' && q.chot && !d.ket_thuc_luc && <ChiaLead id={id} xong={() => { tai(); daDoi(); }} />}
                {module.chuc_nang?.viec && <div {...an('cong_viec')}>
                  {d.ket_thuc_luc && <ViecConMo id={id} duocSua={!!q.sua} lanTai={lanViec} xong={() => { setLanViec((x) => x + 1); tai(); }} />}
                  <KhoiViec id={id} duocSua={q.sua} nguoiDs={nguoiDs} doiNguoi={tai} the={module.chuc_nang?.chung_tu && q.xem_tien ? d : null} giaiDoan={module.buoc} buocId={d.buoc_id} moduleId={module.id} congTyId={d.cong_ty_id} khuVucId={d.khu_vuc_id}
                    phuTrachId={d.phu_trach_id} lanTai={lanViec} ngayLap={lenhSx ? d.ngay_lap : null} truong={d.truong} viecDau={viecDau} />
                </div>}
                {/* Phát sinh (QLCV1 "shared workspace"): hành trình CRM → SX → Lắp đặt, phát sinh, việc giao chéo, lịch hẹn */}
                <div {...an('phat_sinh')}>
                  {/* 245: phân công phát sinh = việc của thẻ có nguồn phát sinh; đổi xong thì khối Việc tải lại */}
                  {module.chuc_nang?.viec && <KhoiPhanCong the={d} module={module} nguoiDs={nguoiDs} duocSua={!!q.sua} hien={!an('phat_sinh').hidden}
                    daDoi={() => { setLanViec((x) => x + 1); tai(); }} />}
                  <KhoiHanhTrinh the={d} module={module} dong={dong} xong={() => { tai(); daDoi(); }} />
                  <KhoiGiaoCheo the={d} module={module} nguoiDs={nguoiDs} xong={tai} />
                  <KhoiGiaoCheo ma="su_kien" the={d} module={module} nguoiDs={nguoiDs} xong={tai} lanMo={lanHen} />
                  <p className="hidden py-10 text-center text-[13px] text-slate-500 only:block">Thẻ này chưa có hành trình, phát sinh hay việc giao chéo.</p>
                </div>
                {module.chuc_nang?.tep && <div {...an('tai_lieu')}>
                  {/* 273: thẻ Sản xuất / Lắp đặt xem tệp Sale chia sẻ từ deal; thẻ CRM chọn tệp chia sẻ */}
                  {['san_xuat', 'ldvc'].includes(module.ma) && <TepTuCrm id={id} />}
                  <KhoiTep id={id} duocSua={q.sua} chiaSe={module.ma === 'crm' && (coQ('crm.ban_giao') ? 'sua' : 'xem')} /></div>}
                {module.ma === 'crm' && module.chuc_nang?.chung_tu && <div {...an('thu_mua')}><KhoiThuMua the={d} hien={!an('thu_mua').hidden} lan={d.cap_nhat_luc} /></div>}
                {module.chuc_nang?.hoi_thoai && <div {...an('hoi_thoai')}><KhoiHoiThoai id={id} lanTai={d.cap_nhat_luc} onSo={setSoTin} /></div>}
                <div {...an('thanh_vien')}>
                  <KhoiThanhVien the={d} module={module} duocSua={!!q.thanh_vien} goi={goi} dang={dang} />
                </div>
                <div {...an('binh_luan')}>
                  {/* onDaXem chỉ xoá "· N mới" trên nhãn — trước đây tải lại cả thẻ, mỗi lần mở / mỗi bình luận tốn thêm một lượt chi_tiet_ban_ghi */}
                  <KhoiBinhLuan key={id} id={id} ds={d.dong_thoi_gian} nguoiDs={nguoiDs} duocTep={q.sua} goi={goi} dang={dang} kieu="binh_luan" onDaXem={() => setD((x) => x && { ...x, binh_luan_chua_doc: 0 })}
                    tinMau={module.tin_mau_binh_luan || []} phanCong={module.chuc_nang?.viec && q.sua ? { the: d, module } : null} onMoi={tai}
                    lenhThe={daXoa ? null : {   // 247: lệnh "/" trong ô bình luận — cùng quyền / cùng đường như nút trên thẻ
                      themViec: module.chuc_nang?.viec && q.sua ? (t) => goi(() => api.post(`/ban-ghi/${id}/viec`, { tieu_de: t })) : null,
                      doiTen: q.sua ? (t) => sua({ tieu_de: t }) : null,
                      hen: coHen ? () => { setTab('phat_sinh'); setLanHen((x) => x + 1); } : null,
                      giao: q.thanh_vien ? () => setHopGiao(true) : null,   // 549: như nút "Đổi phụ trách"
                      buoc: q.chuyen_buoc ? dsNhom.filter((g) => g.id !== d.buoc_id && g.dang_hoat_dong !== false) : [],
                      chuyen,
                    }} />
                </div>
                <div {...an('lich_su')}>
                  <KhoiBinhLuan key={`${id}-ls`} id={id} ds={d.dong_thoi_gian} nguoiDs={nguoiDs} duocTep={false} goi={goi} dang={dang} kieu="lich_su" />
                </div>
                <div {...an('quy_trinh')}>
                  <QuyTrinh d={d} goi={goi} dong={dong} />
                  <NhatKyQuyTrinh id={id} lanTai={d.cap_nhat_luc} />
                  <KhoiKpi id={id} lanTai={d.cap_nhat_luc} />
                  <p className="hidden py-10 text-center text-[13px] text-slate-500 only:block">Thẻ này chưa có quy trình duyệt hay điểm KPI.</p>
                </div>
              </section>
            </div>
          )}
        </div>
      </div>
      {hopLyDo}{hopThang}
      {hoiMoLai && veLai && (
        // Esc chỉ đóng hộp này, không đóng ngăn chi tiết thẻ phía sau
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setHoiMoLai(false); } }}>
          <HopThoai tieuDe="Mở lại thẻ" dong={() => setHoiMoLai(false)}
            moTa={`Thẻ về lại giai đoạn "${veLai.ten}" — giai đoạn trước khi vào "${ht.ten}". Lý do thua / huỷ được gỡ khỏi thẻ, vẫn còn trong dòng thời gian.`}
            chan={<><button autoFocus onClick={() => setHoiMoLai(false)} className="nut nut-phu">Huỷ</button>
              <button onClick={async () => { setHoiMoLai(false); const h = canLyDoLui(module.ma, ht, veLai, d.ket_thuc_luc); const ly = h && await hoiLyDo(h, true); if (!h || ly) dayBuoc(veLai, ly || undefined); }} className="nut nut-chinh">
                <RotateCcw className="size-4" aria-hidden />Mở lại thẻ</button></>} />
        </div>
      )}
      {hoiLui && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setHoiLui(null); } }}>
          <HopThoai tieuDe="Đưa thẻ lùi giai đoạn?" moTa={`Thẻ về lại giai đoạn "${hoiLui.ten}".`} dong={() => setHoiLui(null)}
            chan={<><button autoFocus onClick={() => setHoiLui(null)} className="nut nut-phu">Huỷ</button>
              <button onClick={() => { const b = hoiLui; setHoiLui(null); dayBuoc(b); }} className="nut nut-chinh">
                <RotateCcw className="size-4" aria-hidden />Lùi về "{hoiLui.ten}"</button></>} />
        </div>
      )}
      {hopGiao && d && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setHopGiao(false); } }}>
          <HopThoai tieuDe="Chuyển người phụ trách" dong={() => setHopGiao(false)}
            moTa={khuVucDs.length ? 'Đổi người phụ trách và khu vực. Khu vực có pipeline riêng thì thẻ sang giai đoạn tương ứng của pipeline đó.' : 'Người mới nhận thông báo được giao thẻ.'}
            chan={<><button type="button" onClick={() => setHopGiao(false)} className="nut nut-phu">Huỷ</button>
              <button type="submit" form="hop-giao" disabled={dang} className="nut nut-chinh"><UserRoundCog className="size-4" aria-hidden />Chuyển</button></>}>
            <form id="hop-giao" className="grid gap-3" onSubmit={async (e) => {
              e.preventDefault();
              const f = new FormData(e.currentTarget); const body = {};
              const nguoi = f.get('phu_trach_id') || null; if (nguoi !== (d.phu_trach_id || null)) body.phu_trach_id = nguoi;
              if (khuVucDs.length) { const kv = f.get('khu_vuc_id') || null; if (kv !== (d.khu_vuc_id || null)) body.khu_vuc_id = kv; }
              if (!Object.keys(body).length || await sua(body)) setHopGiao(false);
            }}>
              <label className="block"><span className="nhan-truong">Người phụ trách</span>
                <select name="phu_trach_id" defaultValue={d.phu_trach_id || ''} autoFocus className="o-nhap">
                  <option value="">— Chưa giao —</option>
                  {!nguoiDs.some((n) => n.id === d.phu_trach_id) && d.phu_trach_id && <option value={d.phu_trach_id}>{d.phu_trach}</option>}
                  {nguoiDs.map((n) => <option key={n.id} value={n.id}>{tenKemVai(n)}</option>)}</select></label>
              {khuVucDs.length > 0 && <label className="block"><span className="nhan-truong">Khu vực</span>
                <select name="khu_vuc_id" defaultValue={d.khu_vuc_id || ''} className="o-nhap">
                  <option value="">— Chưa gán —</option>
                  {khuVucDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>}
            </form>
          </HopThoai>
        </div>
      )}
      {sangDeal && d && <HopSangDeal the={d} khach={khach} dich={sangDeal} tenDich={TEN_PIPELINE[sangDeal.nhom === 'lead' ? sangDeal.chuyen_sang : sangDeal.nhom]}
        khuVucDs={khuVucDs} nguoiDs={nguoiDs} batBuoc={module.dieu_kien_deal || []} dong={() => setSangDeal(null)}
        xong={async () => { const b = sangDeal; setSangDeal(null); const moi = await tai(); dayBuoc(moi ? cotCungMa(module.buoc, moi.buoc_id, b) : b); }} />}
      {(hopTt === 'phat_sinh' || hopTt === 'xuong_khac') && <HopSxCon the={d} kieu={hopTt} oLai={module.ma === 'crm'} dong={() => { setHopTt(null); daDoi(); }} />}
      {hopTt === 'ke_hoach' && <HopKeHoachSx the={d} dong={() => setHopTt(null)} xong={(m) => { setHopTt(null); setTb(m); tai(); daDoi(); }} />}
      {hopTt === 'cong_ty' && module.ma === 'crm' && <HopDoiCongTyCrm id={id} dong={() => setHopTt(null)} xong={() => { setHopTt(null); setLanViec((x) => x + 1); tai(); daDoi(); }} />}
      {hopTt === 'cong_ty' && module.ma !== 'crm' && <HopChuyenCongTy id={id} dong={() => setHopTt(null)} xong={() => { setHopTt(null); daDoi(); dong(); }} />}
      {hopTt === 'xoa' && <HopXoaThe id={id} sdt={khach?.sdt} dong={() => setHopTt(null)} xong={() => { setHopTt(null); daDoi(); dong(); }} />}
      {hopTt === 'excel' && <HopNhapExcel theId={id} taoBaoGia dong={() => setHopTt(null)} xong={(r) => {
        setHopTt(null); tai(); daDoi();
        setTb(`Đã nhập ${r.so} dòng hàng${r.baoGia ? ', tạo báo giá nháp (xem ở trang Báo giá)' : ''}${r.dot?.them ? `, thêm ${r.dot.them} đợt thanh toán từ cọc trong file` : ''}${r.dot?.loi ? ` (chưa ghi được đợt cọc: ${r.dot.loi})` : ''}. ${r.loiTep ? `Chưa lưu được file gốc: ${r.loiTep}` : 'File Excel gốc ở tab Tài liệu.'} Món cần mua (phụ kiện, đá, kính, thiết bị) xem ở tab Thu mua.`);
      }} />}
      {giaHan && <HopGiaHanThe deal={module.ma === 'crm' ? id : null} cu={d.han_chot} moi={giaHan.han_chot} ngayLap={module.ma === 'san_xuat' ? d.ngay_lap : null} dong={() => setGiaHan(null)} luu={async (x) => {
        try { await api.patch(`/ban-ghi/${id}`, { ...giaHan, ...x }); } catch (e) { return loiCua(e); }
        setGiaHan(null); await tai(); daDoi(); return ''; }} />}
      {hopHan && <HopDatHan buoc={hopHan.b} han={d?.han_chot} gio={gioHan} dong={() => setHopHan(null)} luu={datHanRoiChuyen} />}
      {banGiao && d && <HopBanGiaoSX the={d} buoc={banGiao} dong={() => setBanGiao(null)}
        xong={(tb) => { setBanGiao(null); if (tb) setTb(tb); setLanViec((x) => x + 1); tai(); daDoi(); }} />}
      {banGiaoLd && d && <HopBanGiaoLD the={d} buoc={banGiaoLd} dong={() => setBanGiaoLd(null)}
        xong={() => { setBanGiaoLd(null); setLanViec((x) => x + 1); tai(); daDoi(); }} />}
      {ghiDe && d && <ghiDe.Hop the={d} buoc={ghiDe.b} lyDoChan={ghiDe.ly} dong={() => setGhiDe(null)}
        xong={() => { setGhiDe(null); setLanViec((x) => x + 1); tai(); daDoi(); }} />}
      {chan && (
        <HopViecChan id={id} buoc={chan.b} duocSua={!!q.sua} dong={() => setChan(null)} daDoi={() => setLanViec((x) => x + 1)}
          chuyenTiep={() => dayBuoc(chan.b, chan.ly)} />
      )}
    </div>
  );
}

// 417: gia hạn deal — gợi ý lý do "Khách" từ hạn chốt của khách quá hạn / chốt trễ
function HopGiaHanThe({ deal, ...p }) {
  return <HopGiaHan {...p} goiY={useGoiYKhach(deal)} />;
}
