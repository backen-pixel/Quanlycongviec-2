/**
 * Báo cáo của một module (CRM dùng trước) trong một kỳ: tổng, theo nhân viên / khu vực / nguồn, theo ngày. API: GET /bao-cao-module (053).
 * Chỉ thẻ người xem thấy; tiền chỉ hiện khi có quyền xem tiền. CRM một thẻ đi suốt: mới = tạo trong kỳ, chốt = 'thang', thua = 'huy'.
 */
import { useEffect, useState } from 'react';
import { Navigate, useParams } from 'react-router-dom';
import clsx from 'clsx';
import { CheckCircle2, Download, Layers, MapPin, Megaphone, Percent, UserPlus, Users, XCircle } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { tienGon, useCongTyCoModule, useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import { CotNgang, CotNgay } from '../components/BieuDoCot';
import { Khoi } from '../components/module/Khoi';
import { gioNgayVN } from '../lib/dinhDang';
import ChonKy, { kyTruoc, useKyUrl } from '../components/module/ChonKy';
import { lech } from '../components/module/TongQuan';
import BangNhom, { tenNguon, xuatCsv } from '../components/module/baoCao/BangNhom';
import BaoCaoNhanVien from '../components/module/baoCao/BaoCaoNhanVien';
import BaoCaoRuiRo from '../components/module/baoCao/BaoCaoRuiRo';
import BaoCaoToChuc from '../components/module/baoCao/BaoCaoToChuc';

const TAB = [['theo_nguoi', 'Theo nhân viên', Users, 'Nhân viên'], ['theo_khu_vuc', 'Theo khu vực', MapPin, 'Khu vực'], ['theo_nguon', 'Theo nguồn', Megaphone, 'Nguồn'],
  ['theo_giai_doan', 'Theo giai đoạn', Layers, 'Giai đoạn']];
// các màn của Báo cáo (160): tổng hợp theo kỳ (053), nhân viên Lead/Deal, rủi ro, tổng quan tổ chức (chỉ khi xem được nhiều công ty)
const MAN = [['tong_hop', 'Tổng hợp'], ['nhan_vien', 'Nhân viên Lead/Deal'], ['rui_ro', 'Rủi ro'], ['to_chuc', 'Tổng quan tổ chức']];

export default function ModuleBaoCao() {
  const { ma } = useParams();
  const { congTy, coQuyen, toi } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const [ky, setKy] = useKyUrl();
  const [tab, setTab] = useState('theo_nguoi');
  const [man, setMan] = useState('tong_hop');
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const kyHopLe = ky.tu && ky.den && ky.tu <= ky.den;

  useEffect(() => {
    if (!congTy?.id || !module?.id || !kyHopLe || man !== 'tong_hop') return undefined;
    let bo = false;
    setD(null); setLoi('');
    const lay = (k) => api.get('/bao-cao-module', { params: { cong_ty_id: congTy.id, module_id: module.id, tu: k.tu, den: k.den } });
    // kỳ liền trước (cùng số ngày) chỉ để hiện chênh lệch — lỗi thì bỏ qua, không chặn số kỳ này
    Promise.all([lay(ky), lay(kyTruoc(ky)).then((r) => r.data.tong).catch(() => null)])
      .then(([r, truoc]) => { if (!bo) setD({ ...r.data, truoc, luc_tai: new Date() }); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTy?.id, module?.id, ky.tu, ky.den, kyHopLe, man]);

  const ctCoModule = useCongTyCoModule(module?.id);
  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem module {module.ten}.</BaoLoi></div>;

  // công ty cùng HST mà người xem được xem module — trên 1 thì có màn Tổng quan tổ chức và lọc công ty ở Rủi ro
  const dsCongTy = (toi?.cong_ty || []).filter((c) => c.he_sinh_thai_id === congTy.he_sinh_thai_id && coQuyen(`${ma}.xem`, c.id)
    && (!ctCoModule || ctCoModule.some((x) => x.id === c.id)));
  const dsMan = MAN.filter(([k]) => k !== 'to_chuc' || dsCongTy.length > 1);
  const [, , , nhanDau] = TAB.find(([k]) => k === tab);
  const ds = d ? (d[tab] || []).map((x) => (tab === 'theo_nguon' ? { ...x, ten: tenNguon(x.ten) } : x)) : [];
  // chỉ thấy tiền một phần thẻ (vd quản lý: tiền của mình, thẻ của cả nhóm) → ghi rõ, không để tưởng là tổng đủ
  const tien = (v) => (d?.xem_tien && v != null ? `${tienGon(v)} đ${d.tien_mot_phan ? ' (một phần)' : ''}` : null);
  // dòng phụ của ô số: chữ cũ (nếu có) + chênh lệch so với kỳ liền trước (chữ + mũi tên như trang Tổng quan)
  const phuSoSanh = (k, cu, tuyChon, mauCu = 'text-slate-500') => {
    const [l, m] = lech(d?.tong[k], d?.truoc?.[k], tuyChon);
    if (!l && !cu) return null;
    return <span className="flex flex-col gap-0.5">{cu && <span className={mauCu}>{cu}</span>}{l && <span className={m}>{l}</span>}</span>;
  };

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Báo cáo']} tieuDe={`Báo cáo ${module.ten}`} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        {man !== 'rui_ro' && <ChonKy tu={ky.tu} den={ky.den} onChange={setKy} />}
        {man === 'tong_hop' && <button disabled={!ds.length} className="nut nut-phu"
          onClick={() => xuatCsv({ tenFile: `bao-cao-${ma}-${tab.replace('theo_', '')}-${ky.tu}-${ky.den}.csv`, nhanDau, ds, tong: d.tong, xemTien: d.xem_tien })}>
          <Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>}
      </DauTrang>
      <div className="mb-6 flex gap-1 overflow-x-auto border-b border-slate-200" role="tablist" aria-label="Loại báo cáo">
        {dsMan.map(([k, t]) => (
          <button key={k} role="tab" aria-selected={man === k} onClick={() => setMan(k)}
            className={clsx('-mb-px whitespace-nowrap border-b-2 px-3 py-2.5 text-[13px] font-semibold transition', man === k ? 'border-accent-600 text-accent-700' : 'border-transparent text-slate-500 hover:text-slate-900')}>{t}</button>))}
      </div>
      {man !== 'tong_hop' && man !== 'rui_ro' && !kyHopLe && <BaoLoi>Chọn đủ từ ngày và đến ngày, từ ngày không sau đến ngày.</BaoLoi>}
      {man === 'nhan_vien' && kyHopLe && <BaoCaoNhanVien ma={ma} congTyId={congTy.id} moduleId={module.id} ky={ky} />}
      {man === 'to_chuc' && kyHopLe && <BaoCaoToChuc ma={ma} moduleId={module.id} ky={ky} />}
      {man === 'rui_ro' && <BaoCaoRuiRo key={congTy.id} ma={ma} moduleId={module.id} dsCongTy={dsCongTy} />}
      {man === 'tong_hop' && <>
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
            <TheSo nhan="Thẻ mới" so={d.tong.moi} icon={UserPlus} tong="lam" phu={phuSoSanh('moi', `${d.tong.dang_mo} đang mở`)} phuMau="text-slate-500" />
            <TheSo nhan="Đã chốt" so={d.tong.chot} icon={CheckCircle2} tong="xanh" phu={phuSoSanh('chot', tien(d.tong.gia_tri), {}, 'text-emerald-600')} phuMau="text-slate-500" />
            <TheSo nhan="Thua / huỷ" so={d.tong.thua} icon={XCircle} tong="do" phu={phuSoSanh('thua', d.tong.qua_han ? `${d.tong.qua_han} quá hạn` : null, { nguoc: true }, 'text-rose-600')}
              phuMau="text-slate-500" />
            <TheSo nhan="Tỉ lệ chốt" so={d.tong.ti_le_chot ?? '—'} donVi={d.tong.ti_le_chot != null ? '%' : ''} icon={Percent} tong="tim"
              phu={phuSoSanh('ti_le_chot', null, { donVi: ' điểm' })} phuMau="text-slate-500" />
          </div>
          {/* 241: doanh thu theo cờ "Tính doanh thu" của giai đoạn thẻ đang đứng — chỉ khi được xem tiền */}
          {d.xem_tien && ['dt_du_kien', 'dt_da_ky', 'dt_hoan_thanh'].some((k) => d.tong[k] != null) && (
            <p className="flex flex-wrap gap-x-5 gap-y-1 text-[13px] text-slate-600">
              {[['dt_du_kien', 'Doanh thu dự kiến (thẻ đang mở)'], ['dt_da_ky', 'Đã ký'], ['dt_hoan_thanh', 'Hoàn thành']].map(([k, t]) => (
                <span key={k}>{t}: <b className="so text-navy-900">{tien(d.tong[k] ?? 0)}</b></span>))}
            </p>)}

          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Nhóm báo cáo">
            {TAB.map(([k, t, Icon, ngan]) => (
              <button key={k} role="tab" aria-selected={tab === k} aria-label={t} onClick={() => setTab(k)}
                className={clsx('flex items-center gap-1.5 rounded-lg px-4 py-2 text-[13px] font-semibold transition', tab === k ? 'bg-accent-600 text-white shadow-sm' : 'text-slate-600 hover:bg-white')}>
                <Icon className="size-4 sm:hidden" aria-hidden /><span className="max-sm:sr-only">{ngan}</span></button>))}
          </div>

          <Khoi tieuDe={TAB.find(([k]) => k === tab)[1]} phu={tab === 'theo_giai_doan' ? 'Giai đoạn hiện tại, gộp theo mã chuẩn' : 'Số thẻ đã chốt trong kỳ'}
            chan={<span>Số liệu tính đến {gioNgayVN(d.luc_tai)}</span>}>
            {ds.length > 0 && (
              <div className="mb-6 border-b border-slate-100 pb-6">
                {tab === 'theo_giai_doan'
                  // theo giai đoạn: thẻ đứng ở giai đoạn nào lúc này (gộp mọi pipeline khu vực theo mã chuẩn)
                  ? <CotNgang ds={ds.map((x) => ({ ten: x.ten, so: x.dang_mo || 0 }))} donVi="Đang mở" tieuDe="Thẻ đang mở theo giai đoạn" />
                  : <CotNgang ds={ds.map((x) => ({ ten: x.ten, so: x.chot || 0 }))} donVi="Chốt" tieuDe={`Thẻ chốt ${TAB.find(([k]) => k === tab)[1].toLowerCase()}`} />}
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
      </>}
    </div>
  );
}
