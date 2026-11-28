/**
 * Tổng quan dự án (266, docs/19 D2) — phân hệ Dự án: mọi deal của công ty đã bàn giao (có thẻ liên kết), mỗi dự án một dòng
 * ba cột CRM → Sản xuất → Lắp đặt (TheNho của khối Hành trình). Thẻ ở công ty khác mình không xem được chỉ hiện tóm tắt, không mở.
 * Không có tiền. Bộ lọc thu trong HopLoc (docs/05).
 */
import { Fragment, useEffect, useMemo, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClockOff, ChevronRight, Factory, RefreshCw, Route, Search, Truck, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN } from '../lib/dinhDang';
import { useModules } from '../lib/module';
import { MODULE_DU_AN } from '../lib/phanHe';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import { CHANG, TheNho } from '../components/module/khoi/KhoiHanhTrinh';

export default function DuAnTongQuan() {
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  if (!dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!dsModule.some((m) => MODULE_DU_AN.includes(m.ma) && coQuyen(`${m.ma}.xem`))) return <Navigate to="/dashboard" replace />;
  return <Trang key={congTy.id} congTy={congTy} />;
}

const LOC_TRONG = { xong: false, tre: false, cong_ty: '', phu_trach: '' };
const dangMo = (p, ma) => p.the.some((x) => x.module_ma === ma && !x.ket_thuc_luc);

function Trang({ congTy }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const tai = () => api.get('/theo-doi-module/du-an', { params: { cong_ty_id: congTy.id } })
    .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [congTy.id]); // eslint-disable-line react-hooks/exhaustive-deps

  const tat = ds || [];
  const dsCongTy = useMemo(() => [...new Set(tat.flatMap((p) => p.the.map((x) => x.cong_ty)).filter((c) => c && c !== congTy.ten))].sort(), [tat, congTy.ten]);
  const dsPhuTrach = useMemo(() => [...new Set(tat.map((p) => p.phu_trach).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi')), [tat]);
  const q = tim.trim().toLowerCase();
  const hien = tat.filter((p) => (loc.xong || p.dang_chay) && (!loc.tre || p.tre)
    && (!loc.cong_ty || p.the.some((x) => x.cong_ty === loc.cong_ty)) && (!loc.phu_trach || p.phu_trach === loc.phu_trach)
    && (!q || [p.tieu_de, p.khach, `#${p.so}`, p.phu_trach, ...p.the.map((x) => x.tieu_de)].some((s) => s?.toLowerCase().includes(q))));
  const chip = [
    loc.tre && { khoa: 'tre', nhan: 'Chỉ dự án trễ', bo: () => datLoc({ tre: false }) },
    loc.cong_ty && { khoa: 'cong_ty', nhan: `Đơn vị: ${loc.cong_ty}`, bo: () => datLoc({ cong_ty: '' }) },
    loc.phu_trach && { khoa: 'phu_trach', nhan: `Phụ trách: ${loc.phu_trach}`, bo: () => datLoc({ phu_trach: '' }) },
    loc.xong && { khoa: 'xong', nhan: 'Gồm dự án đã xong', bo: () => datLoc({ xong: false }) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map((v) => <option key={v} value={v}>{v}</option>)}</select></label>);
  const dangChay = tat.filter((p) => p.dang_chay);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan']} tieuDe="Tổng quan dự án" phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <button onClick={() => tai()} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <Link to="/du-an/phat-sinh" className="nut nut-phu"><Wrench className="size-4" aria-hidden />Phát sinh</Link>
      </DauTrang>

      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <TheSo nhan="Đang sản xuất" so={dangChay.filter((p) => dangMo(p, 'san_xuat')).length} icon={Factory} tong="lam" />
        <TheSo nhan="Đang lắp đặt" so={dangChay.filter((p) => dangMo(p, 'ldvc')).length} icon={Truck} tong="xanh" />
        <TheSo nhan="Trễ hạn" so={dangChay.filter((p) => p.tre).length} icon={AlarmClockOff} tong="do" />
        <TheSo nhan="Phát sinh mở" so={dangChay.reduce((s, p) => s + p.phat_sinh_mo, 0)} icon={Wrench} tong="vang" />
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm deal, khách, #số, thẻ xưởng…" aria-label="Tìm dự án" className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="du-an.tong-quan" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
          <div className="space-y-2.5">
            {chon('Đơn vị xưởng / lắp đặt', 'cong_ty', dsCongTy)}
            {chon('Phụ trách deal', 'phu_trach', dsPhuTrach)}
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.tre} onChange={(e) => datLoc({ tre: e.target.checked })} />Chỉ dự án có khâu trễ hạn</label>
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.xong} onChange={(e) => datLoc({ xong: e.target.checked })} />Gồm dự án đã xong</label>
          </div>
        </HopLoc>
        <span className="so ml-auto text-[13px] text-slate-500">{hien.length} dự án</span>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : !tat.length ? (
          <p className="the p-10 text-center text-[13px] text-slate-500">Chưa có dự án nào — deal thành dự án khi được bàn giao Sản xuất
            (cờ "Bàn giao Sản xuất" ở <Link to="/modules/crm/settings" className="text-accent-700 hover:underline">Cài đặt CRM → Pipeline</Link>, hoặc nút Bàn giao trong khối Hành trình của deal).</p>)
        : !hien.length ? <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án nào khớp bộ lọc.</p>
          : <div className="space-y-3">{hien.map((p) => <DongDuAn key={p.id} p={p} />)}</div>}
    </div>
  );
}

/** Một dự án: đầu dòng (deal, khách, phụ trách, ngày lắp, trạng thái, phát sinh mở) + ba cột CRM → Sản xuất → Lắp đặt (+ module khác nếu luồng đi tiếp). */
function DongDuAn({ p }) {
  const khac = [...new Map(p.the.filter((x) => !CHANG.some(([m]) => m === x.module_ma)).map((x) => [x.module_ma, [x.module_ma, x.module, Route]])).values()];
  const cot = [...CHANG, ...khac].map(([ma, ten, Icon]) => [ma, ten, Icon, ma === 'crm' ? [p] : p.the.filter((x) => x.module_ma === ma)]);
  return (
    <section className="the p-4" aria-label={`Dự án #${p.so} ${p.tieu_de}`}>
      <div className="mb-3 flex flex-wrap items-center gap-x-3 gap-y-1">
        <span className="min-w-0 truncate text-[14px] font-semibold"><span className="so text-slate-500">#{p.so}</span> {p.tieu_de}</span>
        {p.khach && <span className="truncate text-[13px] text-slate-600">{p.khach}</span>}
        {p.tre ? <Nhan mau="do">Trễ hạn</Nhan> : p.dang_chay ? <Nhan mau="lam">Đang chạy</Nhan> : <Nhan mau="xanh">Đã xong</Nhan>}
        {p.phat_sinh_mo > 0 && <Nhan mau="vang">{p.phat_sinh_mo} phát sinh mở</Nhan>}
        <span className="so ml-auto text-[12px] text-slate-500">{p.phu_trach || 'Chưa giao'}{p.ngay_lap && ` · Lắp ${ngayVN(p.ngay_lap)}`}</span>
      </div>
      <ol className="flex flex-col gap-2 md:flex-row md:items-stretch">
        {cot.map(([ma, ten, Icon, ds], i) => (
          <Fragment key={ma}>
            {i > 0 && <li aria-hidden className="flex justify-center text-slate-300 md:items-center"><ChevronRight className="size-4 rotate-90 md:rotate-0" /></li>}
            <li className={clsx('min-w-0 flex-1 rounded-xl p-2', ds.some((x) => x.qua_han) ? 'bg-rose-50/60' : 'bg-slate-50')}>
              <div className="mb-1.5 flex items-center gap-1.5 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><Icon className="size-3.5" aria-hidden />{ten}</div>
              <div className="space-y-1.5">
                {ds.map((x) => <TheNho key={x.id} x={x} />)}
                {!ds.length && <p className="px-1 py-2 text-[13px] text-slate-400">Chưa bàn giao</p>}
              </div>
            </li>
          </Fragment>))}
      </ol>
    </section>
  );
}
