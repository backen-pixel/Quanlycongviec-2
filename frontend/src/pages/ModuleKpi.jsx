/**
 * KPI của module (CRM dùng trước, migration 100): Bảng xếp hạng tháng (người / khu vực) và Scorecard từng người.
 * Kỳ = tháng (cạnh tiêu đề, không phải bộ lọc); công ty = công ty đang chọn; khu vực lọc trong HopLoc. API: /kpi.
 * Quản lý công ty đặt mục tiêu và bấm "Tính lại" (đọc lại nhật ký tháng theo quy tắc hiện hành).
 */
import { useEffect, useState } from 'react';
import { Link, Navigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ListOrdered, Loader2, Lock, LockOpen, RefreshCw, Settings, UserRound } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import ONgay from '../components/ONgay';
import XepHang from '../components/module/kpi/XepHang';
import Scorecard from '../components/module/kpi/Scorecard';
import { thangNay } from '../components/module/kpi/kpi';

const TAB = [['xep_hang', 'Bảng xếp hạng', ListOrdered], ['scorecard', 'Phiếu điểm tháng', UserRound]];

export default function ModuleKpi() {
  const { ma } = useParams();
  const [tham, setTham] = useSearchParams();
  const { congTy, coQuyen, toi, laQuanTriHst } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const thang = /^\d{4}-\d{2}$/.test(tham.get('month') || '') ? tham.get('month') : thangNay();
  const tab = tham.get('tab') === 'scorecard' ? 'scorecard' : 'xep_hang';
  const nv = tham.get('employee') || toi?.nhan_vien?.id;
  const [lan, setLan] = useState(0);         // tăng → tải lại sau khi tính lại / đặt mục tiêu
  const [tinh, setTinh] = useState({ dang: false, tb: '', loi: '' });
  const [khoa, setKhoa] = useState(null);    // { khoa, khoa_boi, khoa_luc } của tháng đang xem (201)
  useEffect(() => {
    if (!congTy?.id || !module?.id) return undefined;
    let bo = false;
    setKhoa(null);
    api.get('/kpi/khoa', { params: { cong_ty_id: congTy.id, module_id: module.id, thang } }).then((r) => { if (!bo) setKhoa(r.data); }).catch(() => {});
    return () => { bo = true; };
  }, [congTy?.id, module?.id, thang, lan]);
  const dat = (k, v) => { const p = new URLSearchParams(tham); if (v) p.set(k, v); else p.delete(k); setTham(p, { replace: true }); };

  // chỉ để ẩn / hiện nút — DB kiểm lại (kpi_quan_ly)
  const quanLy = laQuanTriHst() || toi?.vai_tro?.[congTy?.id] === 'quan_tri';

  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem mục {module.ten}.</BaoLoi></div>;

  async function doiKhoa() {
    if (khoa?.khoa && !window.confirm(`Mở khoá KPI tháng ${thang.slice(5)}/${thang.slice(0, 4)}? Điểm mới sẽ được ghi và có thể bấm Tính lại.`)) return;
    setTinh({ dang: true, tb: '', loi: '' });
    try {
      await api.put('/kpi/khoa', { cong_ty_id: congTy.id, module_id: module.id, thang, khoa: !khoa?.khoa });
      setTinh({ dang: false, tb: khoa?.khoa ? 'Đã mở khoá tháng.' : 'Đã khoá tháng: điểm giữ nguyên, Tính lại không ghi đè.', loi: '' });
      setLan((x) => x + 1);
    } catch (e) { setTinh({ dang: false, tb: '', loi: loiCua(e) }); }
  }

  async function tinhLai() {
    setTinh({ dang: true, tb: '', loi: '' });
    try {
      const r = await api.post('/kpi/tinh-lai', { cong_ty_id: congTy.id, module_id: module.id, thang });
      setTinh({ dang: false, tb: `Đã tính lại tháng ${thang.slice(5)}/${thang.slice(0, 4)}: ${r.data.so_dong} dòng điểm.`, loi: '' });
      setLan((x) => x + 1);
    } catch (e) { setTinh({ dang: false, tb: '', loi: loiCua(e) }); }
  }

  const chung = { congTy, module, thang, lan, quanLy, xemNguoi: (id) => { const p = new URLSearchParams(tham); p.set('tab', 'scorecard'); p.set('employee', id); setTham(p); } };
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'KPI']} tieuDe={`KPI ${module.ten}`} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <ONgay thang className="o-nhap !w-36" value={thang} aria-label="Tháng" max={thangNay()}
          onChange={(e) => e.target.value && dat('month', e.target.value)} />
        {khoa?.khoa && <Nhan mau="vang"><Lock className="mr-1 inline size-3.5" aria-hidden />Đã khoá{khoa.khoa_boi ? ` · ${khoa.khoa_boi}` : ''}</Nhan>}
        {quanLy && khoa && <button className="nut nut-phu" disabled={tinh.dang} onClick={doiKhoa}
          title={khoa.khoa ? 'Mở khoá để điểm mới được ghi và tính lại được' : 'Khoá tháng: giữ nguyên điểm, không ghi điểm mới, Tính lại không ghi đè'}>
          {khoa.khoa ? <LockOpen className="size-4" aria-hidden /> : <Lock className="size-4" aria-hidden />}<span className="max-sm:sr-only">{khoa.khoa ? 'Mở khoá' : 'Khoá kỳ'}</span></button>}
        {quanLy && <button className="nut nut-phu" disabled={tinh.dang || khoa?.khoa} onClick={tinhLai}
          title={khoa?.khoa ? 'Tháng đã khoá — mở khoá trước khi tính lại' : 'Đọc lại lịch sử thẻ của tháng theo quy tắc điểm hiện hành'}>
          {tinh.dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <RefreshCw className="size-4" aria-hidden />}<span className="max-sm:sr-only">Tính lại</span></button>}
        <Link to={`/modules/${ma}/settings?tab=kpi`} className="nut nut-phu" aria-label="Quy tắc điểm"><Settings className="size-4" aria-hidden /><span className="max-sm:sr-only">Quy tắc điểm</span></Link>
      </DauTrang>
      {tinh.loi && <div className="mb-4"><BaoLoi>{tinh.loi}</BaoLoi></div>}
      {tinh.tb && <p role="status" className="mb-4 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tinh.tb}</p>}
      <div className="mb-6 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Mục KPI">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => dat('tab', k === 'xep_hang' ? '' : k)}
            className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-4 py-2 text-[13px] font-semibold transition', tab === k ? 'bg-accent-600 text-white shadow-sm' : 'text-slate-600 hover:bg-white')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      {tab === 'xep_hang'
        ? <XepHang {...chung} doiMucTieu={() => setLan((x) => x + 1)} />
        : <Scorecard {...chung} nv={nv} chonNguoi={(id) => dat('employee', id)} />}
    </div>
  );
}
