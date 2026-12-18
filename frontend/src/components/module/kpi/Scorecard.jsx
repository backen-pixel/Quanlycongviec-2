import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { CheckCircle2, Target, Trophy } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { BaoLoi, TheSo } from '../../HuyHieu';
import { CotNgay } from '../../BieuDoCot';
import { TienDo } from './XepHang';
import { Khoi } from '../Khoi';
import { gioNgayVN } from '../../../lib/dinhDang';
import { soDiem, tenSuKienCua } from './kpi';
import { NutCsv, xuatCsv } from '../baoCao/BangNhom';

// ngày giờ theo docs/05 mục 7 (HH:mm dd/mm/yyyy), không dùng toLocaleString
const gio = gioNgayVN;

/** Scorecard một người một tháng: điểm / mục tiêu, điểm theo sự kiện, theo ngày, từng dòng sổ (tên thẻ chỉ hiện khi mình thấy thẻ). */
export default function Scorecard({ congTy, module, thang, lan, nv, chonNguoi }) {
  const TEN_SU_KIEN = tenSuKienCua(module.ma);
  const { coQuyen } = useAuth();
  const [nguoi, setNguoi] = useState([]);
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoi(r.data)).catch(() => {}); }, [congTy.id]);
  useEffect(() => {
    if (!nv) return undefined;
    let bo = false;
    setD(null); setLoi('');
    api.get('/kpi/scorecard', { params: { cong_ty_id: congTy.id, module_id: module.id, thang, nhan_vien_id: nv } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTy.id, module.id, thang, nv, lan]);

  const tiLe = d?.muc_tieu_diem ? Math.round((100 * d.diem) / d.muc_tieu_diem) : null;
  const dsChon = nguoi.some((n) => n.id === nv) || !d?.nguoi ? nguoi : [{ id: nv, ho_ten: d.nguoi.ten }, ...nguoi];
  return (
    <div className="space-y-4">
      <label className="flex max-w-sm items-center gap-2 text-[13px]"><span className="shrink-0 text-slate-500">Nhân viên</span>
        <select className="o-nhap !h-9 w-full" value={nv || ''} onChange={(e) => chonNguoi(e.target.value)}>
          {!nv && <option value="">— Chọn —</option>}
          {dsChon.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}
        </select></label>
      {!nv && <p className="text-[13px] text-slate-500">Chọn một nhân viên để xem scorecard.</p>}
      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {nv && d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <>
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
            <TheSo nhan="Điểm tháng" so={Number(d.diem)} icon={Trophy} tong="lam" />
            <TheSo nhan="Mục tiêu điểm" so={d.muc_tieu_diem == null ? '—' : Number(d.muc_tieu_diem)} icon={Target} tong="vang"
              phu={tiLe == null ? 'Chưa đặt mục tiêu' : `Đạt ${tiLe}%`} phuMau="text-slate-500" />
            <TheSo nhan="Số chốt" so={d.so_chot} icon={CheckCircle2} tong="xanh" phu={d.muc_tieu_chot != null ? `mục tiêu ${d.muc_tieu_chot}` : null} phuMau="text-slate-500" />
            <div className="the flex flex-col justify-center gap-2 p-5"><span className="nhan-nho text-slate-500">Tiến độ</span><TienDo tiLe={tiLe} /></div>
          </div>
          <div className="grid grid-cols-1 gap-6 xl:grid-cols-[minmax(0,1fr)_380px]">
            <Khoi tieuDe="Điểm theo ngày">
              {/* shortcut: ngày âm điểm vẽ cột 0 (biểu đồ chung chỉ vẽ số ≥ 0); số thật xem ở bảng bên */}
              <CotNgay ds={d.theo_ngay.map((x) => ({ ngay: x.ngay, so: Math.max(0, Number(x.diem)) }))} donVi="điểm" tieuDe="Điểm theo ngày" />
            </Khoi>
            <Khoi tieuDe={`Phiếu điểm — ${d.nguoi?.ten || dsChon.find((n) => n.id === nv)?.ho_ten || ''}`} phu="Theo sự kiện"
              chan={<><span className="nhan-nho">Tổng điểm</span><span><b className="so text-2xl text-accent-600">{soDiem(d.diem)}</b>
                {d.muc_tieu_diem != null && <span className="so text-slate-500"> / {soDiem(d.muc_tieu_diem)}</span>}</span></>}>
              {!d.theo_su_kien.length ? <p className="py-6 text-center text-[13px] text-slate-500">Chưa có điểm trong tháng.</p> : (
                <ul className="space-y-2.5 text-[13px]">
                  {d.theo_su_kien.map((x) => (
                    <li key={`${x.su_kien}-${x.buoc}`} className={`flex items-center gap-3 rounded-lg px-4 py-3 ${Number(x.diem) < 0 ? 'bg-rose-50 text-rose-700' : 'bg-slate-50'}`}>
                      <span className="min-w-0 flex-1 font-medium">{TEN_SU_KIEN[x.su_kien]}{x.buoc && <span className="font-normal opacity-75"> · {x.buoc}</span>}
                        <span className="so block text-xs font-normal opacity-75">{x.so_lan} lần</span></span>
                      <span className="so text-right text-base font-bold">{Number(x.diem) > 0 ? '+' : ''}{soDiem(x.diem)}</span>
                    </li>))}
                </ul>)}
            </Khoi>
          </div>
          <section className="the p-5 sm:p-6">
            <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
              <h2 className="text-lg font-semibold">Sổ điểm <span className="text-xs font-normal text-slate-500">{d.dong.length} dòng gần nhất</span></h2>
              <NutCsv disabled={!d.dong.length} onClick={() => xuatCsv({ tenFile: `kpi-${module.ma}-phieu-diem-${thang}-${d.nguoi?.ten || nv}.csv`, nhanDau: 'Lúc',
                ten: (x) => gio(x.luc), ds: d.dong,
                cot: [[(x) => TEN_SU_KIEN[x.su_kien], 'Sự kiện'], ['buoc', 'Giai đoạn'], [(x) => (x.tieu_de ? `#${x.so} ${x.tieu_de}` : ''), 'Thẻ'], ['diem', 'Điểm']] })} />
            </div>
            {!d.dong.length ? <p className="py-6 text-center text-[13px] text-slate-500">Chưa có dòng nào.</p> : (
              <ul className="divide-y divide-slate-100 text-[13px]">
                {d.dong.map((x, i) => (
                  <li key={i} className="flex flex-wrap items-center gap-x-3 gap-y-0.5 py-2">
                    <span className="so w-32 shrink-0 text-xs text-slate-500">{gio(x.luc)}</span>
                    <span className="min-w-0 flex-1">{TEN_SU_KIEN[x.su_kien]}{x.buoc && ` · ${x.buoc}`}
                      {x.tieu_de && coQuyen(`${module.ma}.xem`)
                        ? <Link to={`/modules/${module.ma}?record=${x.ban_ghi_id}`} className="ml-2 text-accent-700 hover:underline">#{x.so} {x.tieu_de}</Link>
                        : <span className="ml-2 text-slate-400">(thẻ ngoài phạm vi xem)</span>}</span>
                    <span className={`so w-14 text-right font-semibold ${Number(x.diem) < 0 ? 'text-rose-600' : ''}`}>{Number(x.diem) > 0 ? '+' : ''}{soDiem(x.diem)}</span>
                  </li>))}
              </ul>)}
          </section>
        </>
      )}
    </div>
  );
}
