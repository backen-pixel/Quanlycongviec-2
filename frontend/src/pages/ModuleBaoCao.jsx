/**
 * Báo cáo của một module (CRM dùng trước) trong một kỳ: tổng, theo nhân viên / khu vực / nguồn, theo ngày. API: GET /bao-cao-module (053).
 * Chỉ thẻ người xem thấy; tiền chỉ hiện khi có quyền xem tiền. CRM một thẻ đi suốt: mới = tạo trong kỳ, chốt = 'thang', thua = 'huy'.
 */
import { useEffect, useState } from 'react';
import { Navigate, useParams } from 'react-router-dom';
import clsx from 'clsx';
import { CheckCircle2, Download, MapPin, Megaphone, Percent, UserPlus, Users, XCircle } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { tienGon, useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import { CotNgang, CotNgay } from '../components/BieuDoCot';
import { Khoi } from '../components/module/Khoi';
import { gioNgayVN } from '../lib/dinhDang';
import ChonKy, { kyMacDinh } from '../components/module/ChonKy';
import BangNhom, { tenNguon, xuatCsv } from '../components/module/baoCao/BangNhom';

const TAB = [['theo_nguoi', 'Theo nhân viên', Users, 'Nhân viên'], ['theo_khu_vuc', 'Theo khu vực', MapPin, 'Khu vực'], ['theo_nguon', 'Theo nguồn', Megaphone, 'Nguồn']];

export default function ModuleBaoCao() {
  const { ma } = useParams();
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const [ky, setKy] = useState(kyMacDinh);
  const [tab, setTab] = useState('theo_nguoi');
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const kyHopLe = ky.tu && ky.den && ky.tu <= ky.den;

  useEffect(() => {
    if (!congTy?.id || !module?.id || !kyHopLe) return undefined;
    let bo = false;
    setD(null); setLoi('');
    api.get('/bao-cao-module', { params: { cong_ty_id: congTy.id, module_id: module.id, tu: ky.tu, den: ky.den } })
      .then((r) => { if (!bo) setD({ ...r.data, luc_tai: new Date() }); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTy?.id, module?.id, ky.tu, ky.den, kyHopLe]);

  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem module {module.ten}.</BaoLoi></div>;

  const [, , , nhanDau] = TAB.find(([k]) => k === tab);
  const ds = d ? (d[tab] || []).map((x) => (tab === 'theo_nguon' ? { ...x, ten: tenNguon(x.ten) } : x)) : [];
  // chỉ thấy tiền một phần thẻ (vd quản lý: tiền của mình, thẻ của cả nhóm) → ghi rõ, không để tưởng là tổng đủ
  const tien = (v) => (d?.xem_tien && v != null ? `${tienGon(v)} đ${d.tien_mot_phan ? ' (một phần)' : ''}` : null);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Báo cáo']} tieuDe={`Báo cáo ${module.ten}`} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <ChonKy tu={ky.tu} den={ky.den} onChange={setKy} />
        <button disabled={!ds.length} className="nut nut-phu"
          onClick={() => xuatCsv({ tenFile: `bao-cao-${ma}-${tab.replace('theo_', '')}-${ky.tu}-${ky.den}.csv`, nhanDau, ds, tong: d.tong, xemTien: d.xem_tien })}>
          <Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
      </DauTrang>
      {!kyHopLe && <BaoLoi>Chọn đủ từ ngày và đến ngày, từ ngày không sau đến ngày.</BaoLoi>}
      {kyHopLe && d === false && <BaoLoi>{loi}</BaoLoi>}
      {kyHopLe && d === null && (
        <div className="space-y-4">
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">{[1, 2, 3, 4].map((i) => <div key={i} className="h-28 animate-pulse rounded-2xl bg-slate-100" />)}</div>
          <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        </div>
      )}
      {d && (
        <div className="space-y-6">
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
            <TheSo nhan="Thẻ mới" so={d.tong.moi} icon={UserPlus} tong="lam" phu={`${d.tong.dang_mo} đang mở`} phuMau="text-slate-500" />
            <TheSo nhan="Đã chốt" so={d.tong.chot} icon={CheckCircle2} tong="xanh" phu={tien(d.tong.gia_tri)} />
            <TheSo nhan="Thua / huỷ" so={d.tong.thua} icon={XCircle} tong="do" phu={d.tong.qua_han ? `${d.tong.qua_han} quá hạn` : null} />
            <TheSo nhan="Tỉ lệ chốt" so={d.tong.ti_le_chot ?? '—'} donVi={d.tong.ti_le_chot != null ? '%' : ''} icon={Percent} tong="tim" />
          </div>

          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Nhóm báo cáo">
            {TAB.map(([k, t, Icon, ngan]) => (
              <button key={k} role="tab" aria-selected={tab === k} aria-label={t} onClick={() => setTab(k)}
                className={clsx('flex items-center gap-1.5 rounded-lg px-4 py-2 text-[13px] font-semibold transition', tab === k ? 'bg-accent-600 text-white shadow-sm' : 'text-slate-600 hover:bg-white')}>
                <Icon className="size-4 sm:hidden" aria-hidden /><span className="max-sm:sr-only">{ngan}</span></button>))}
          </div>

          <Khoi tieuDe={TAB.find(([k]) => k === tab)[1]} phu="Số thẻ đã chốt trong kỳ"
            chan={<span>Số liệu tính đến {gioNgayVN(d.luc_tai)}</span>}>
            {ds.length > 0 && (
              <div className="mb-6 border-b border-slate-100 pb-6">
                <CotNgang ds={ds.map((x) => ({ ten: x.ten, so: x.chot || 0 }))} donVi="Chốt" tieuDe={`Thẻ chốt ${TAB.find(([k]) => k === tab)[1].toLowerCase()}`} />
              </div>
            )}
            <BangNhom nhanDau={nhanDau} ds={ds} tong={d.tong} xemTien={d.xem_tien} tienMotPhan={d.tien_mot_phan} avatar={tab === 'theo_nguoi'} />
          </Khoi>

          <Khoi tieuDe="Theo ngày" phu={`${d.theo_ngay.length} ngày`}>
            <div className="grid gap-6 lg:grid-cols-2">
              <div><h3 className="nhan-nho mb-3">Thẻ mới</h3>
                <CotNgay ds={d.theo_ngay.map((x) => ({ ngay: x.ngay, so: x.moi }))} donVi="thẻ" tieuDe="Thẻ mới theo ngày" /></div>
              <div><h3 className="nhan-nho mb-3">Đã chốt</h3>
                <CotNgay ds={d.theo_ngay.map((x) => ({ ngay: x.ngay, so: x.chot }))} donVi="thẻ" tieuDe="Thẻ chốt theo ngày" /></div>
            </div>
          </Khoi>
        </div>
      )}
    </div>
  );
}
