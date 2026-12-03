/**
 * Tổng quan dự án (266 → 284 → 287, docs/23 đợt T1) — màn làm việc hằng ngày của người quản lý tổng các dự án của công ty.
 *   A1 dải hành trình 7 chặng (bấm để lọc) · A2 bốn thẻ số dự báo + nhãn "Chưa có hạn" · A3 "Cần xử lý hôm nay" · vùng khối ERP (T2, T3 gắn sau)
 *   · A4 danh sách dự án ba kiểu xem: Danh sách · Kanban theo 7 chặng · Hạn.
 * Dự án = deal đã chốt (kể cả chưa bàn giao) + chuỗi thẻ liên kết. Chỉ xem; số liệu do ds_du_an / du_an_can_xu_ly tính theo quyền từng thẻ,
 * thẻ ở công ty khác mình không xem được chỉ hiện tóm tắt. Không có tiền. Bộ lọc chung thu trong HopLoc (docs/05), nhớ lần trước trên máy.
 */
import { useEffect, useMemo, useState } from 'react';
import { Link, Navigate, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { Activity, AlarmClockOff, AlertTriangle, CalendarClock, CalendarOff, CircleCheck, Columns3, List, RefreshCw, Search, UserRound, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { CHANG7, DU_BAO, LOC_TRONG, demChang, demDuBao, khopDanhSach, khopNen, viecTiepTheo } from '../lib/duAn';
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
const rieng = (ds, k) => [...new Set(ds.map((p) => p[k]).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi'));

function Trang({ congTy, coToi }) {
  const nho = useMemo(docNho, []);
  const [tham] = useSearchParams();
  const [ds, setDs] = useState(null);
  const [can, setCan] = useState(null);     // hàng đợi "Cần xử lý hôm nay"
  const [loi, setLoi] = useState('');
  const [loiCan, setLoiCan] = useState('');
  const [tim, setTim] = useState('');
  const [kieu, setKieu] = useState(() => (KIEU.some(([k]) => k === nho.kieu) ? nho.kieu : window.innerWidth < 768 ? 'han' : 'ds'));
  const [loc, setLoc] = useState(() => ({ ...LOC_TRONG, ...nho.loc }));
  // docs/26 M3: /du-an?cua_toi=1 mở thẳng "Dự án của tôi"; 421: máy chủ lọc phụ trách deal = mình theo id
  const [cuaToi, setCuaToi] = useState(() => coToi && (tham.get('cua_toi') === '1' || !!nho.cua_toi));
  const [lan, setLan] = useState(0);   // tăng khi bấm Làm mới → các khối ERP tải lại
  const [ngayLich, setNgayLich] = useState(null);   // { ngay, ids } — ngày đang chọn trên Lịch tổng: chỉ xem dự án có việc ngày đó
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  useEffect(() => { ghiNho({ loc, kieu, cua_toi: cuaToi }); }, [loc, kieu, cuaToi]);
  const tai = () => {
    const params = { cong_ty_id: congTy.id };
    api.get('/theo-doi-module/du-an', { params: { ...params, ...(cuaToi && { cua_toi: 1 }) } }).then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
    api.get('/theo-doi-module/du-an/can-xu-ly', { params }).then((r) => { setCan(r.data); setLoiCan(''); }).catch((e) => { setCan((x) => x || []); setLoiCan(loiCua(e)); });
  };
  useEffect(() => { tai(); }, [congTy.id, cuaToi]); // eslint-disable-line react-hooks/exhaustive-deps

  const tat = ds || [];
  const nay = homNay();
  const dsXuong = useMemo(() => rieng(tat, 'xuong'), [tat]);
  const dsDoiLap = useMemo(() => rieng(tat, 'doi_lap'), [tat]);
  const dsPhuTrach = useMemo(() => rieng(tat, 'phu_trach'), [tat]);
  // lọc nền (xưởng, đội lắp, phụ trách, ngày lắp, ô tìm) áp cho mọi khối; chặng / dự báo / đã xong chỉ áp cho danh sách bên dưới
  const nen = tat.filter((p) => khopNen(p, loc, tim) && (!ngayLich || ngayLich.ids.has(p.id)));
  const idNen = new Set(nen.map((p) => p.id));
  const dem = demDuBao(nen);
  const hien = nen.filter((p) => khopDanhSach(p, loc, nay, kieu === 'kanban'));
  // M3: việc tiếp theo của Sale = dòng "Cần xử lý" gấp nhất của dự án (hàng đợi đã xếp gấp trước), không có thì suy từ chặng
  const canDau = useMemo(() => { const m = new Map(); for (const r of can || []) if (!m.has(r.deal_id)) m.set(r.deal_id, r); return m; }, [can]);
  const chip = [
    loc.chang && { khoa: 'chang', nhan: `Chặng: ${loc.chang === 'xong' ? 'Xong tháng này' : CHANG7.find(([m]) => m === loc.chang)?.[1]}`, bo: () => datLoc({ chang: '' }) },
    loc.du_bao && { khoa: 'du_bao', nhan: `Dự báo: ${DU_BAO[loc.du_bao]?.[0]}`, bo: () => datLoc({ du_bao: '' }) },
    loc.xuong && { khoa: 'xuong', nhan: `Xưởng: ${loc.xuong}`, bo: () => datLoc({ xuong: '' }) },
    loc.doi_lap && { khoa: 'doi_lap', nhan: `Đội lắp: ${loc.doi_lap}`, bo: () => datLoc({ doi_lap: '' }) },
    loc.phu_trach && { khoa: 'phu_trach', nhan: `Phụ trách: ${loc.phu_trach}`, bo: () => datLoc({ phu_trach: '' }) },
    (loc.lap_tu || loc.lap_den) && { khoa: 'lap', nhan: `Lắp ${loc.lap_tu ? `từ ${ngayVN(loc.lap_tu)}` : ''} ${loc.lap_den ? `đến ${ngayVN(loc.lap_den)}` : ''}`.trim(), bo: () => datLoc({ lap_tu: '', lap_den: '' }) },
    loc.xong && { khoa: 'xong', nhan: 'Gồm dự án đã xong', bo: () => datLoc({ xong: false }) },
    ngayLich && { khoa: 'ngay_lich', nhan: `Ngày ${ngayVN(ngayLich.ngay)} trên lịch`, bo: () => setNgayLich(null) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map((v) => (Array.isArray(v) ? <option key={v[0]} value={v[0]}>{v[1]}</option> : <option key={v} value={v}>{v}</option>))}</select></label>);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', cuaToi ? 'Của tôi' : 'Tổng quan']} tieuDe={cuaToi ? 'Dự án của tôi' : 'Tổng quan dự án'} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <button onClick={() => { tai(); lamMoiTongQuanErp(); setLan((x) => x + 1); }} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <Link to="/du-an/phat-sinh" className="nut nut-phu"><Wrench className="size-4" aria-hidden />Phát sinh</Link>
        <ChuongDuAn />
      </DauTrang>

      <DaiHanhTrinh dem={demChang(nen, nay)} chon={loc.chang} onChon={(ma) => datLoc({ chang: ma })} />

      <div className="mb-3 grid grid-cols-2 gap-3 lg:grid-cols-4">
        {THE_SO.map(([ma, nhan, k, Icon, tong]) => (
          <button key={k} type="button" aria-pressed={loc.du_bao === ma} onClick={() => datLoc({ du_bao: loc.du_bao === ma ? '' : ma })} title={ma ? `Chỉ xem dự án ${nhan.toLowerCase()}` : 'Xem mọi dự án đang chạy'}
            className={clsx('block w-full rounded-2xl text-left', loc.du_bao === ma && ma && 'ring-2 ring-accent-600')}>
            <TheSo nhan={nhan} so={dem[k]} icon={Icon} tong={tong} /></button>))}
      </div>
      {(dem.chua_han > 0 || loc.du_bao === 'chua_han') && (
        <button type="button" aria-pressed={loc.du_bao === 'chua_han'} onClick={() => datLoc({ du_bao: loc.du_bao === 'chua_han' ? '' : 'chua_han' })}
          className={clsx('mb-3 inline-flex h-9 items-center gap-1.5 rounded-full border px-3 text-[13px] font-medium', loc.du_bao === 'chua_han' ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
          <CalendarOff className="size-4" aria-hidden />Chưa có hạn: <span className="so font-semibold">{dem.chua_han}</span></button>)}

      <div className="mb-6 mt-3 flex flex-col gap-6 xl:flex-row xl:items-start">
        <CanXuLy ds={can && can.filter((r) => idNen.has(r.deal_id))} loi={loiCan} />
        {/* Vùng các khối ERP (docs/23 nhóm B): phiên điều phối gắn khối của T2 (Sản xuất, Giao lắp, Phát sinh, Lịch tổng) và T3 (Vật tư, Tiền)
            vào đây. Để rỗng thì vùng tự ẩn và "Cần xử lý hôm nay" chiếm cả hàng. Bộ lọc nền đang áp: biến `loc`, danh sách dự án đã lọc: `nen`. */}
        <div data-khoi-erp key={lan} className="min-w-0 flex-1 space-y-4 empty:hidden">
          <KhoiSanXuat congTyId={congTy.id} />
          <KhoiGiaoLap congTyId={congTy.id} />
          <KhoiVatTu congTyId={congTy.id} />
          <KhoiTien congTyId={congTy.id} />
          <KhoiPhatSinh congTyId={congTy.id} />
          <LichTong congTyId={congTy.id} onChonNgay={(ngay, ids) => setNgayLich(ngay ? { ngay, ids: new Set(ids) } : null)} />
        </div>
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm deal, khách, #số, xưởng, thẻ…" aria-label="Tìm dự án" className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="du-an.tong-quan" chip={chip} onXoa={() => { setLoc(LOC_TRONG); setNgayLich(null); }}>
          <div className="space-y-2.5">
            {chon('Chặng', 'chang', CHANG7.map(([ma, ten]) => [ma, ma === 'xong' ? 'Xong tháng này' : ten]))}
            {chon('Dự báo', 'du_bao', Object.entries(DU_BAO).map(([ma, [ten]]) => [ma, ten]))}
            {chon('Xưởng', 'xuong', dsXuong)}
            {chon('Đội lắp', 'doi_lap', dsDoiLap)}
            {chon('Phụ trách deal', 'phu_trach', dsPhuTrach)}
            <div className="grid grid-cols-2 gap-2">
              <label className="block"><span className="nhan-truong">Lắp từ ngày</span><ONgay value={loc.lap_tu} onChange={(e) => datLoc({ lap_tu: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
              <label className="block"><span className="nhan-truong">Đến ngày</span><ONgay value={loc.lap_den} onChange={(e) => datLoc({ lap_den: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
            </div>
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.xong} onChange={(e) => datLoc({ xong: e.target.checked })} />Gồm dự án đã xong</label>
          </div>
        </HopLoc>
        {coToi && <button type="button" onClick={() => { setDs(null); setCuaToi(!cuaToi); }} aria-pressed={cuaToi}
          className={clsx('nut !h-10 text-[13px]', cuaToi ? 'nut-chinh' : 'nut-phu')} title="Dự án mình phụ trách deal" data-huong-dan="du-an-cua-toi">
          <UserRound className="size-4" aria-hidden />Của tôi</button>}
        <div className="ml-auto flex items-center gap-3">
          <span className="so text-[13px] text-slate-500">{hien.length} dự án</span>
          <div className="flex gap-0.5 rounded-lg bg-slate-100 p-0.5" role="group" aria-label="Kiểu xem">
            {KIEU.map(([k, ten, Icon]) => (
              <button key={k} type="button" onClick={() => setKieu(k)} aria-pressed={kieu === k} aria-label={`Kiểu xem ${ten}`}
                className={clsx('flex h-9 items-center gap-1.5 rounded-md px-2.5 text-[13px] font-semibold transition', kieu === k ? 'bg-white text-accent-700 shadow-sm ring-1 ring-blue-200' : 'text-slate-600 hover:bg-white')}>
                <Icon className="size-4" aria-hidden /><span className="max-sm:sr-only">{ten}</span></button>))}
          </div>
        </div>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : !tat.length && cuaToi ? <p className="the p-10 text-center text-[13px] text-slate-500">Bạn chưa phụ trách deal nào đã thành dự án. Bấm lại "Của tôi" để xem mọi dự án.</p>
        : !tat.length ? (
          <p className="the p-10 text-center text-[13px] text-slate-500">Chưa có dự án nào — deal thành dự án khi đã chốt (vào cột có cờ "Bàn giao Sản xuất" ở{' '}
            <Link to="/modules/crm/settings" className="text-accent-700 hover:underline">Cài đặt CRM → Pipeline</Link>, hoặc thắng) hay đã bàn giao Sản xuất.</p>)
        : !hien.length ? <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án nào khớp bộ lọc.</p>
          : kieu === 'kanban' ? <KanbanChang ds={hien} />
            : kieu === 'han' ? <XemHan ds={hien} />
              : <div className="space-y-2"><DauBangDuAn />{hien.map((p) => <DongDuAn key={p.id} p={p} tiep={cuaToi ? viecTiepTheo(p, canDau.get(p.id)) || false : undefined} />)}</div>}
    </div>
  );
}
