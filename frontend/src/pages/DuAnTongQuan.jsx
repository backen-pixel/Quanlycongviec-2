/**
 * Tổng quan dự án (266 → 284 → 287, docs/23 đợt T1; bản gọn docs/30) — màn làm việc hằng ngày của người quản lý tổng các dự án của công ty.
 * Từ trên xuống trả lời ba câu: (1) "Cần xử lý hôm nay" · (2) bốn thẻ số dự báo (trễ / nguy cơ; "chưa có hạn" ghi dưới thẻ Đang chạy)
 *   · (3) dải hành trình 7 chặng (bấm để lọc) · rồi danh sách dự án ba kiểu xem: Danh sách · Kanban theo 7 chặng · Hạn.
 * Nút phụ đầu trang gom vào menu "Thao tác". Các khối ERP (Sản xuất, Giao – lắp, Vật tư, Tiền, Phát sinh, Lịch tổng) thu trong
 * "Số liệu các phần" cuối trang, đóng sẵn, nhớ lần trước trên máy. Góc phải đầu trang chừa cho nút chuông thông báo (phần tử cuối của DauTrang).
 * Dự án = deal đã chốt (kể cả chưa bàn giao) + chuỗi thẻ liên kết. Chỉ xem; số liệu do ds_du_an / du_an_can_xu_ly tính theo quyền từng thẻ,
 * thẻ ở công ty khác mình không xem được chỉ hiện tóm tắt. Không có tiền. Bộ lọc chung thu trong HopLoc (docs/05), nhớ lần trước trên máy.
 */
import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, Navigate, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { Activity, AlarmClockOff, AlertTriangle, CalendarClock, ChevronDown, CircleCheck, Columns3, LayoutGrid, List, MoreHorizontal, RefreshCw, Search, UserRound, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { CHANG7, DU_BAO, LOAI_CAN, LOC_TRONG, demChang, demDuBao, khopDanhSach, khopNen, viecTiepTheo } from '../lib/duAn';
import { useModules } from '../lib/module';
import { MODULE_DU_AN } from '../lib/phanHe';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import ONgay from '../components/ONgay';
import CanXuLy from '../components/duAn/CanXuLy';
import ChuongDuAn from '../components/duAn/ChuongDuAn';
import DaiHanhTrinh from '../components/duAn/DaiHanhTrinh';
import DongDuAn, { DauBangDuAn } from '../components/duAn/DongDuAn';
import { KanbanChang, XemHan } from '../components/duAn/XemNhom';
// docs/23 nhóm B: khối từng phần ERP (T2: 288, T3: 289–290) — khối nào người xem không có quyền thì tự ẩn
import KhoiSanXuat from '../components/duAn/tongQuan/KhoiSanXuat';
import KhoiGiaoLap from '../components/duAn/tongQuan/KhoiGiaoLap';
import KhoiVatTu from '../components/duAn/tongQuan/KhoiVatTu';
import KhoiTien from '../components/duAn/tongQuan/KhoiTien';
import KhoiPhatSinh from '../components/duAn/tongQuan/KhoiPhatSinh';
import LichTong from '../components/duAn/tongQuan/LichTong';
import { lamMoiTongQuanErp } from '../components/duAn/tongQuan/useTongQuanErp';

export default function DuAnTongQuan() {
  const { congTy, coQuyen, toi } = useAuth();
  const coToi = !!toi?.nhan_vien?.id;   // 421: "Của tôi" = phụ trách deal là mình, máy chủ lọc theo id (không theo họ tên)
  const dsModule = useModules(congTy?.id);
  if (!dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!dsModule.some((m) => MODULE_DU_AN.includes(m.ma) && coQuyen(`${m.ma}.xem`))) return <Navigate to="/dashboard" replace />;
  return <Trang key={congTy.id} congTy={congTy} coToi={coToi} />;
}

const KIEU = [['ds', 'Danh sách', List], ['kanban', 'Kanban', Columns3], ['han', 'Hạn', CalendarClock]];
const THE_SO = [['', 'Đang chạy', 'dang_chay', Activity, 'lam'], ['dung', 'Đúng tiến độ', 'dung', CircleCheck, 'xanh'],
  ['nguy_co', 'Nguy cơ trễ', 'nguy_co', AlertTriangle, 'vang'], ['tre', 'Trễ hạn', 'tre', AlarmClockOff, 'do']];
// bộ lọc + kiểu xem lần trước, nhớ trên máy này (C1); chế độ riêng tư không ghi được thì thôi
const KHO = 'du-an.tong-quan';
const docNho = () => { try { return JSON.parse(localStorage.getItem(KHO)) || {}; } catch { return {}; } };
const ghiNho = (x) => { try { localStorage.setItem(KHO, JSON.stringify(x)); } catch { /* không nhớ được cũng không sao */ } };
const MUC = 'flex h-10 w-full items-center gap-2 rounded-lg px-3 text-left text-[13px] font-medium text-slate-700 hover:bg-slate-100';

// Menu "Thao tác" của đầu trang (docs/05 mục 4: nút phụ gom vào một menu). Đóng khi chọn mục, bấm ra ngoài hoặc Esc.
function MenuThaoTac({ onLamMoi }) {
  const ref = useRef(null);
  const dong = () => { if (ref.current) ref.current.open = false; };
  useEffect(() => {
    const ngoai = (e) => { if (!ref.current?.contains(e.target)) dong(); };
    document.addEventListener('pointerdown', ngoai);
    return () => document.removeEventListener('pointerdown', ngoai);
  }, []);
  return (
    <details ref={ref} className="relative" onKeyDown={(e) => e.key === 'Escape' && dong()}>
      <summary className="nut nut-phu cursor-pointer list-none [&::-webkit-details-marker]:hidden" title="Thao tác" aria-label="Thao tác">
        <MoreHorizontal className="size-4" aria-hidden /><span className="max-sm:sr-only">Thao tác</span></summary>
      <div className="absolute right-0 z-20 mt-1 w-56 rounded-xl max-sm:left-0 max-sm:right-auto border border-slate-200 bg-white p-1 shadow-lg" onClick={dong}>
        <button type="button" onClick={onLamMoi} className={MUC}><RefreshCw className="size-4" aria-hidden />Làm mới số liệu</button>
        <Link to="/projects/changes" className={MUC}><Wrench className="size-4" aria-hidden />Quản lý phát sinh</Link>
      </div>
    </details>
  );
}

const rieng = (ds, k) => [...new Set(ds.map((p) => p[k]).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi'));

function Trang({ congTy, coToi }) {
  const nho = useMemo(docNho, []);
  const [tham] = useSearchParams();
  const [ds, setDs] = useState(null);
  const [can, setCan] = useState(null);     // hàng đợi "Cần xử lý hôm nay"
  const [truoc, setTruoc] = useState(null); // 610: số deal ở các chặng trước bàn giao xưởng {chặng: {so, tre}}
  const [loi, setLoi] = useState('');
  const [loiCan, setLoiCan] = useState('');
  const [tim, setTim] = useState('');
  const [tbHan, setTbHan] = useState('');   // tin sau khi kéo đổi hạn ở kiểu xem Hạn
  const [kieu, setKieu] = useState(() => (KIEU.some(([k]) => k === nho.kieu) ? nho.kieu : window.innerWidth < 768 ? 'han' : 'ds'));
  const [loc, setLoc] = useState(() => ({ ...LOC_TRONG, ...nho.loc }));
  // docs/26 M3: /projects?mine=1 mở thẳng "Dự án của tôi"; 421: máy chủ lọc phụ trách deal = mình theo id
  const [cuaToi, setCuaToi] = useState(() => coToi && (tham.get('mine') === '1' || !!nho.cua_toi));
  const [lan, setLan] = useState(0);   // tăng khi bấm Làm mới → các khối ERP tải lại
  const [ngayLich, setNgayLich] = useState(null);   // { ngay, ids } — ngày đang chọn trên Lịch tổng: chỉ xem dự án có việc ngày đó
  const [erp, setErp] = useState(!!nho.erp);   // docs/30: "Số liệu các phần" đóng sẵn; đã mở thì lần sau mở sẵn
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  useEffect(() => { ghiNho({ loc, kieu, cua_toi: cuaToi, erp }); }, [loc, kieu, cuaToi, erp]);
  const tai = () => {
    const params = { cong_ty_id: congTy.id };
    // 640: danh sách + "Cần xử lý" trong một lần gọi (máy chủ chỉ tính ds_du_an một lần). Lỗi: giữ ds như cũ, không giả làm danh sách rỗng (số 0, "Chưa có dự án"); hai khối cùng báo
    api.get('/theo-doi-module/du-an/tong-quan', { params: { ...params, ...(cuaToi && { cua_toi: 1 }) } })
      .then((r) => { setDs(r.data.ds); setCan(r.data.can); setLoi(''); setLoiCan(''); })
      .catch((e) => { setLoi(loiCua(e)); setCan((x) => x || []); setLoiCan(loiCua(e)); });
    api.get('/theo-doi-module/du-an/chang-truc', { params }).then((r) => setTruoc(r.data)).catch(() => setTruoc(null));   // 610: lỗi / CSDL chưa áp → dải ghi "—" ở chặng 1–4
  };
  useEffect(() => { tai(); }, [congTy.id, cuaToi]); // eslint-disable-line react-hooks/exhaustive-deps

  const tat = ds || [];
  const nay = homNay();
  const dsXuong = useMemo(() => rieng(tat, 'xuong'), [tat]);
  const dsDoiLap = useMemo(() => rieng(tat, 'doi_lap'), [tat]);
  const dsPhuTrach = useMemo(() => rieng(tat, 'phu_trach'), [tat]);
  // lọc nền (xưởng, đội lắp, phụ trách, ngày lắp, ô tìm) áp cho mọi khối; chặng / dự báo / đã xong chỉ áp cho danh sách bên dưới
  // lọc "Cần xử lý": deal có dòng loại đó trong hàng đợi (du_an_can_xu_ly)
  const idCan = useMemo(() => (loc.can ? new Set((can || []).filter((r) => r.loai === loc.can).map((r) => r.deal_id)) : null), [can, loc.can]);
  const nen = tat.filter((p) => khopNen(p, loc, tim, idCan) && (!ngayLich || ngayLich.ids.has(p.id)));
  const idNen = new Set(nen.map((p) => p.id));
  const dem = demDuBao(nen);
  const hien = nen.filter((p) => khopDanhSach(p, loc, nay, kieu === 'kanban'));
  // M3: việc tiếp theo của Sale = dòng "Cần xử lý" gấp nhất của dự án (hàng đợi đã xếp gấp trước), không có thì suy từ chặng
  const canDau = useMemo(() => { const m = new Map(); for (const r of can || []) if (!m.has(r.deal_id)) m.set(r.deal_id, r); return m; }, [can]);
  const chip = [
    loc.chang && { khoa: 'chang', nhan: `Chặng: ${loc.chang === 'xong' ? 'Hoàn thành tháng này' : CHANG7.find(([m]) => m === loc.chang)?.[1]}`, bo: () => datLoc({ chang: '' }) },
    loc.du_bao && { khoa: 'du_bao', nhan: `Dự báo: ${DU_BAO[loc.du_bao]?.[0]}`, bo: () => datLoc({ du_bao: '' }) },
    loc.xuong && { khoa: 'xuong', nhan: `Xưởng: ${loc.xuong}`, bo: () => datLoc({ xuong: '' }) },
    loc.doi_lap && { khoa: 'doi_lap', nhan: `Đội lắp: ${loc.doi_lap}`, bo: () => datLoc({ doi_lap: '' }) },
    loc.phu_trach && { khoa: 'phu_trach', nhan: `Phụ trách: ${loc.phu_trach}`, bo: () => datLoc({ phu_trach: '' }) },
    (loc.lap_tu || loc.lap_den) && { khoa: 'lap', nhan: `Lắp ${loc.lap_tu ? `từ ${ngayVN(loc.lap_tu)}` : ''} ${loc.lap_den ? `đến ${ngayVN(loc.lap_den)}` : ''}`.trim(), bo: () => datLoc({ lap_tu: '', lap_den: '' }) },
    loc.can && { khoa: 'can', nhan: `Cần xử lý: ${LOAI_CAN.find(([k]) => k === loc.can)?.[1]}`, bo: () => datLoc({ can: '' }) },
    loc.ps_mo && { khoa: 'ps_mo', nhan: 'Có phát sinh đang mở', bo: () => datLoc({ ps_mo: false }) },
    (loc.han_tu || loc.han_den) && { khoa: 'han', nhan: `Hạn ${loc.han_tu ? `từ ${ngayVN(loc.han_tu)}` : ''} ${loc.han_den ? `đến ${ngayVN(loc.han_den)}` : ''}`.trim(), bo: () => datLoc({ han_tu: '', han_den: '' }) },
    loc.xong && { khoa: 'xong', nhan: 'Gồm dự án đã xong', bo: () => datLoc({ xong: false }) },
    ngayLich && { khoa: 'ngay_lich', nhan: `Ngày ${ngayVN(ngayLich.ngay)} trên lịch`, bo: () => setNgayLich(null) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map((v) => (Array.isArray(v) ? <option key={v[0]} value={v[0]}>{v[1]}</option> : <option key={v} value={v}>{v}</option>))}</select></label>);

  return (
    // điện thoại (flex-col + order): danh sách dự án lên ngay sau "Cần xử lý"; 4 ô số và dải chặng (cũng lọc được trong Bộ lọc) xuống dưới danh sách.
    // Trước đó danh sách nằm sau ~1.800px số liệu, mở trang không thấy tên dự án nào (pkmax-bit 19/12).
    <div className="flex flex-col p-4 md:block md:p-8">
      <DauTrang duong={['Dự án', cuaToi ? 'Của tôi' : 'Tổng quan']} tieuDe={cuaToi ? 'Dự án của tôi' : 'Tổng quan dự án'} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <MenuThaoTac onLamMoi={() => { tai(); lamMoiTongQuanErp(); setLan((x) => x + 1); }} />
        {/* góc phải: chừa cho nút chuông thông báo theo dự án (phiên 440–444 chèn ngay dưới dòng này) */}
        <ChuongDuAn />
      </DauTrang>

      {/* lọc theo danh sách dự án: chưa có danh sách thì chờ (không ghi "Không có việc"); danh sách lỗi thì ẩn khối, dải lỗi bên dưới đã báo */}
      {!(ds === null && loi) && <CanXuLy ds={ds && can && can.filter((r) => idNen.has(r.deal_id))} loi={loiCan} />}

      <div className="mb-4 grid grid-cols-2 gap-3 max-md:order-1 max-md:mt-4 lg:grid-cols-4">
        {THE_SO.map(([ma, nhan, k, Icon, tong]) => (
          <button key={k} type="button" aria-pressed={loc.du_bao === ma} onClick={() => datLoc({ du_bao: loc.du_bao === ma ? '' : ma })} title={ma ? `Chỉ xem dự án ${nhan.toLowerCase()}` : 'Xem mọi dự án đang chạy'}
            className={clsx('block w-full rounded-2xl text-left', loc.du_bao === ma && ma && 'ring-2 ring-accent-600')}>
            {/* "chưa có hạn" ghi dưới thẻ Đang chạy; lọc riêng ở Bộ lọc → Dự báo → Chưa có hạn */}
            <TheSo nhan={nhan} so={ds ? dem[k] : '—'} icon={Icon} tong={tong} phu={!ma && dem.chua_han > 0 ? `${dem.chua_han} chưa có hạn` : undefined} phuMau="text-slate-500" /></button>))}
      </div>

      {ds && <div className="max-md:order-1"><DaiHanhTrinh dem={demChang(nen, nay)} truoc={truoc} chon={loc.chang} onChon={(ma) => datLoc({ chang: ma })} /></div>}

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm deal, khách, #số, xưởng, thẻ…" aria-label="Tìm dự án" className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="du-an.tong-quan" chip={chip} onXoa={() => { setLoc(LOC_TRONG); setNgayLich(null); }}>
          <div className="space-y-2.5">
            {chon('Chặng', 'chang', CHANG7.map(([ma, ten]) => [ma, ma === 'xong' ? 'Hoàn thành tháng này' : ten]))}
            {chon('Dự báo', 'du_bao', Object.entries(DU_BAO).map(([ma, [ten]]) => [ma, ten]))}
            {chon('Xưởng', 'xuong', dsXuong)}
            {chon('Đội lắp', 'doi_lap', dsDoiLap)}
            {chon('Phụ trách deal', 'phu_trach', dsPhuTrach)}
            {chon('Cần xử lý', 'can', LOAI_CAN)}
            <div className="grid grid-cols-2 gap-2">
              <label className="block"><span className="nhan-truong">Hạn đang chạy từ</span><ONgay value={loc.han_tu} onChange={(e) => datLoc({ han_tu: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
              <label className="block"><span className="nhan-truong">Đến ngày</span><ONgay value={loc.han_den} onChange={(e) => datLoc({ han_den: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
            </div>
            <div className="grid grid-cols-2 gap-2">
              <label className="block"><span className="nhan-truong">Lắp từ ngày</span><ONgay value={loc.lap_tu} onChange={(e) => datLoc({ lap_tu: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
              <label className="block"><span className="nhan-truong">Đến ngày</span><ONgay value={loc.lap_den} onChange={(e) => datLoc({ lap_den: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
            </div>
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.xong} onChange={(e) => datLoc({ xong: e.target.checked })} />Gồm dự án đã xong</label>
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.ps_mo} onChange={(e) => datLoc({ ps_mo: e.target.checked })} />Có phát sinh đang mở</label>
          </div>
        </HopLoc>
        {coToi && <button type="button" onClick={() => { setDs(null); setCuaToi(!cuaToi); }} aria-pressed={cuaToi}
          className={clsx('nut !h-10 text-[13px]', cuaToi ? 'nut-chinh' : 'nut-phu')} title="Dự án mình phụ trách deal" data-huong-dan="du-an-cua-toi">
          <UserRound className="size-4" aria-hidden />Của tôi</button>}
        <div className="ml-auto flex items-center gap-3">
          {ds && <span className="so text-[13px] text-slate-500">{hien.length} dự án</span>}
          <div className="flex gap-0.5 rounded-lg bg-slate-100 p-0.5" role="group" aria-label="Kiểu xem">
            {KIEU.map(([k, ten, Icon]) => (
              <button key={k} type="button" onClick={() => setKieu(k)} aria-pressed={kieu === k} aria-label={`Kiểu xem ${ten}`}
                className={clsx('flex h-9 items-center gap-1.5 rounded-md px-2.5 text-[13px] font-semibold transition', kieu === k ? 'bg-white text-accent-700 shadow-sm ring-1 ring-blue-200' : 'text-slate-600 hover:bg-white')}>
                <Icon className="size-4" aria-hidden /><span className="max-sm:sr-only">{ten}</span></button>))}
          </div>
        </div>
      </div>

      <BaoLoi thuLai={() => { setLoi(''); tai(); }}>{loi}</BaoLoi>
      {tbHan && <p role="status" className="mb-3 flex items-start gap-2 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tbHan}
        <button type="button" onClick={() => setTbHan('')} className="ml-auto text-xs font-semibold hover:underline">Ẩn</button></p>}
      {ds === null ? !loi && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : !tat.length && cuaToi ? <p className="the p-10 text-center text-[13px] text-slate-500">Bạn chưa phụ trách deal nào đã thành dự án. Bấm lại "Của tôi" để xem mọi dự án.</p>
        : !tat.length ? (
          <p className="the p-10 text-center text-[13px] text-slate-500">Chưa có dự án nào — deal thành dự án khi đã chốt (vào cột có cờ "Bàn giao Sản xuất" ở{' '}
            <Link to="/modules/crm/settings" className="text-accent-700 hover:underline">Cài đặt CRM → Pipeline</Link>, hoặc thắng) hay đã bàn giao Sản xuất.</p>)
        : !hien.length ? <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án nào khớp bộ lọc.</p>
          : kieu === 'kanban' ? <KanbanChang ds={hien} />
            : kieu === 'han' ? <XemHan ds={hien} onDoi={(tb) => { setTbHan(tb); tai(); }} />
              : <div className="space-y-2"><DauBangDuAn />{hien.map((p) => <DongDuAn key={p.id} p={p} tiep={viecTiepTheo(p, canDau.get(p.id))} />)}</div>}

      {/* docs/23 nhóm B, thu gọn ở docs/30: chỉ tải khi mở; khối nào người xem không có quyền thì tự ẩn. Bộ lọc nền: `loc`, danh sách đã lọc: `nen`. */}
      <section className="mt-6 max-md:order-2" aria-label="Số liệu các phần">
        <button type="button" onClick={() => { if (erp) setNgayLich(null); setErp(!erp); }} aria-expanded={erp}
          className="the flex min-h-12 w-full flex-wrap items-center gap-x-2 gap-y-0.5 px-4 py-3 text-left text-[15px] font-semibold hover:bg-slate-50">
          <LayoutGrid className="size-4 text-slate-500" aria-hidden />Số liệu các phần
          <span className="text-xs font-normal text-slate-500">Sản xuất · Giao – lắp · Vật tư · Tiền · Phát sinh · Lịch tổng</span>
          <ChevronDown className={clsx('ml-auto size-4 text-slate-500 transition-transform', erp && 'rotate-180')} aria-hidden /></button>
        {erp && (
          <div data-khoi-erp key={lan} className="mt-4 space-y-4">
            <KhoiSanXuat congTyId={congTy.id} />
            <KhoiGiaoLap congTyId={congTy.id} />
            <KhoiVatTu congTyId={congTy.id} />
            <KhoiTien congTyId={congTy.id} />
            <KhoiPhatSinh congTyId={congTy.id} />
            <LichTong congTyId={congTy.id} onChonNgay={(ngay, ids) => setNgayLich(ngay ? { ngay, ids: new Set(ids) } : null)} />
          </div>)}
      </section>
    </div>
  );
}
