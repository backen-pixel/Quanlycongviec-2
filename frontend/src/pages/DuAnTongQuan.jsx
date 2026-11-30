/**
 * Tổng quan dự án (266 → 284, docs/22 P1) — phân hệ Dự án: mọi deal của công ty đã bàn giao (có thẻ liên kết).
 * Bốn thẻ số bấm để lọc theo dự báo (Đang chạy · Đúng tiến độ · Nguy cơ trễ · Trễ hạn) + nhãn "Chưa có hạn" (nhóm riêng, không tính là đúng tiến độ).
 * Ba kiểu xem: Danh sách (ba cột CRM → Sản xuất → Lắp đặt) · Kanban theo chặng · Hạn. Chỉ xem; số liệu do ds_du_an tính theo quyền từng thẻ.
 * Thẻ ở công ty khác mình không xem được chỉ hiện tóm tắt. Không có tiền. Bộ lọc thu trong HopLoc (docs/05).
 */
import { useEffect, useMemo, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import clsx from 'clsx';
import { Activity, AlarmClockOff, AlertTriangle, CalendarClock, CalendarOff, CircleCheck, Columns3, List, RefreshCw, Search, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { DU_BAO, dangChay, demDuBao } from '../lib/duAn';
import { useModules } from '../lib/module';
import { MODULE_DU_AN } from '../lib/phanHe';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import DongDuAn from '../components/duAn/DongDuAn';
import { KanbanChang, XemHan } from '../components/duAn/XemNhom';

export default function DuAnTongQuan() {
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  if (!dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!dsModule.some((m) => MODULE_DU_AN.includes(m.ma) && coQuyen(`${m.ma}.xem`))) return <Navigate to="/dashboard" replace />;
  return <Trang key={congTy.id} congTy={congTy} />;
}

const LOC_TRONG = { du_bao: '', xong: false, cong_ty: '', phu_trach: '' };
const KIEU = [['ds', 'Danh sách', List], ['kanban', 'Kanban', Columns3], ['han', 'Hạn', CalendarClock]];
const THE_SO = [['', 'Đang chạy', 'dang_chay', Activity, 'lam'], ['dung', 'Đúng tiến độ', 'dung', CircleCheck, 'xanh'],
  ['nguy_co', 'Nguy cơ trễ', 'nguy_co', AlertTriangle, 'vang'], ['tre', 'Trễ hạn', 'tre', AlarmClockOff, 'do']];

function Trang({ congTy }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [kieu, setKieu] = useState('ds');
  const [loc, setLoc] = useState(LOC_TRONG);
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const tai = () => api.get('/theo-doi-module/du-an', { params: { cong_ty_id: congTy.id } })
    .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [congTy.id]); // eslint-disable-line react-hooks/exhaustive-deps

  const tat = ds || [];
  const dsCongTy = useMemo(() => [...new Set(tat.flatMap((p) => p.the.map((x) => x.cong_ty)).filter((c) => c && c !== congTy.ten))].sort(), [tat, congTy.ten]);
  const dsPhuTrach = useMemo(() => [...new Set(tat.map((p) => p.phu_trach).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi')), [tat]);
  const q = tim.trim().toLowerCase();
  // thẻ số đếm trên danh sách đã qua tìm kiếm + lọc đơn vị / phụ trách; lọc dự báo chỉ áp cho danh sách bên dưới
  const nen = tat.filter((p) => (!loc.cong_ty || p.the.some((x) => x.cong_ty === loc.cong_ty)) && (!loc.phu_trach || p.phu_trach === loc.phu_trach)
    && (!q || [p.tieu_de, p.khach, `#${p.so}`, p.phu_trach, ...p.the.map((x) => x.tieu_de)].some((s) => s?.toLowerCase().includes(q))));
  const dem = demDuBao(nen);
  // Kanban luôn có cột Xong nên gồm cả dự án đã xong; lọc theo dự báo thì chỉ còn dự án đang chạy
  const hien = nen.filter((p) => (loc.du_bao ? dangChay(p) && p.du_bao === loc.du_bao : loc.xong || kieu === 'kanban' || dangChay(p)));
  const chip = [
    loc.du_bao && { khoa: 'du_bao', nhan: `Dự báo: ${DU_BAO[loc.du_bao][0]}`, bo: () => datLoc({ du_bao: '' }) },
    loc.cong_ty && { khoa: 'cong_ty', nhan: `Đơn vị: ${loc.cong_ty}`, bo: () => datLoc({ cong_ty: '' }) },
    loc.phu_trach && { khoa: 'phu_trach', nhan: `Phụ trách: ${loc.phu_trach}`, bo: () => datLoc({ phu_trach: '' }) },
    loc.xong && { khoa: 'xong', nhan: 'Gồm dự án đã xong', bo: () => datLoc({ xong: false }) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map((v) => (Array.isArray(v) ? <option key={v[0]} value={v[0]}>{v[1]}</option> : <option key={v} value={v}>{v}</option>))}</select></label>);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan']} tieuDe="Tổng quan dự án" phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <button onClick={() => tai()} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <Link to="/du-an/phat-sinh" className="nut nut-phu"><Wrench className="size-4" aria-hidden />Phát sinh</Link>
      </DauTrang>

      <div className="mb-3 grid grid-cols-2 gap-3 lg:grid-cols-4">
        {THE_SO.map(([ma, nhan, k, Icon, tong]) => (
          <button key={k} type="button" aria-pressed={loc.du_bao === ma} onClick={() => datLoc({ du_bao: loc.du_bao === ma ? '' : ma })} title={ma ? `Chỉ xem dự án ${nhan.toLowerCase()}` : 'Xem mọi dự án đang chạy'}
            className={clsx('block w-full rounded-2xl text-left', loc.du_bao === ma && ma && 'ring-2 ring-accent-600')}>
            <TheSo nhan={nhan} so={dem[k]} icon={Icon} tong={tong} /></button>))}
      </div>
      {(dem.chua_han > 0 || loc.du_bao === 'chua_han') && (
        <button type="button" aria-pressed={loc.du_bao === 'chua_han'} onClick={() => datLoc({ du_bao: loc.du_bao === 'chua_han' ? '' : 'chua_han' })}
          className={clsx('mb-5 inline-flex h-9 items-center gap-1.5 rounded-full border px-3 text-[13px] font-medium', loc.du_bao === 'chua_han' ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
          <CalendarOff className="size-4" aria-hidden />Chưa có hạn: <span className="so font-semibold">{dem.chua_han}</span></button>)}

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm deal, khách, #số, thẻ xưởng…" aria-label="Tìm dự án" className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="du-an.tong-quan" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
          <div className="space-y-2.5">
            {chon('Dự báo', 'du_bao', Object.entries(DU_BAO).map(([ma, [ten]]) => [ma, ten]))}
            {chon('Đơn vị xưởng / lắp đặt', 'cong_ty', dsCongTy)}
            {chon('Phụ trách deal', 'phu_trach', dsPhuTrach)}
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.xong} onChange={(e) => datLoc({ xong: e.target.checked })} />Gồm dự án đã xong</label>
          </div>
        </HopLoc>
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
        : !tat.length ? (
          <p className="the p-10 text-center text-[13px] text-slate-500">Chưa có dự án nào — deal thành dự án khi được bàn giao Sản xuất
            (cờ "Bàn giao Sản xuất" ở <Link to="/modules/crm/settings" className="text-accent-700 hover:underline">Cài đặt CRM → Pipeline</Link>, hoặc nút Bàn giao trong khối Hành trình của deal).</p>)
        : !hien.length ? <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án nào khớp bộ lọc.</p>
          : kieu === 'kanban' ? <KanbanChang ds={hien} />
            : kieu === 'han' ? <XemHan ds={hien} />
              : <div className="space-y-3">{hien.map((p) => <DongDuAn key={p.id} p={p} />)}</div>}
    </div>
  );
}
