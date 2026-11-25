/**
 * Tab "Nhân viên Lead/Deal" của Báo cáo (160, như CrmStaffLeadDealReport của QLCV1): mỗi người phụ trách một dòng —
 * lead nhận, chuyển Deal, lên Khách, chốt, thua trong kỳ; tỉ lệ Lead → Deal → Khách theo lứa lead nhận trong kỳ.
 * Bấm một số → danh sách thẻ của ô đó, mở được từng thẻ.
 */
import { useEffect, useState } from 'react';
import { ArrowRightLeft, CheckCircle2, Percent, UserPlus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { tienGon } from '../../../lib/module';
import { BaoLoi, TheSo } from '../../HuyHieu';
import { Khoi } from '../Khoi';
import { BangChiSo, COT_CHI_SO, DrillThe } from './chung';
import { NutCsv, xuatCsv } from './BangNhom';

export default function BaoCaoNhanVien({ ma, congTyId, moduleId, ky }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [drill, setDrill] = useState(null);

  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/bao-cao-module/nhan-vien', { params: { cong_ty_id: congTyId, module_id: moduleId, tu: ky.tu, den: ky.den } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTyId, moduleId, ky.tu, ky.den]);

  if (d === false) return <BaoLoi>{loi}</BaoLoi>;
  if (!d) return <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />;
  const t = d.tong;
  const moO = (dong, k) => setDrill({
    tieuDe: `${COT_CHI_SO.find(([x]) => x === k)[1]} — ${dong ? dong.ten : 'mọi người'}`,
    thamSo: { cong_ty_id: congTyId, module_id: moduleId, tu: ky.tu, den: ky.den, chi_so: k, ...(dong && { nguoi: dong.id ?? 'chua_giao' }) },
  });

  return (
    <div className="space-y-6">
      <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Lead nhận" so={t.lead_nhan} icon={UserPlus} tong="lam" phu={`${t.dang_mo} thẻ đang mở`} phuMau="text-slate-500" />
        <TheSo nhan="Chuyển Deal" so={t.chuyen_deal} icon={ArrowRightLeft} tong="tim" phu={`${t.chuyen_khach} lên Khách`} phuMau="text-slate-500" />
        <TheSo nhan="Đã chốt" so={t.chot} icon={CheckCircle2} tong="xanh"
          phu={d.xem_tien && t.gia_tri != null ? `${tienGon(t.gia_tri)} đ${d.tien_mot_phan ? ' (một phần)' : ''}` : null} />
        <TheSo nhan="Lead → Deal" so={t.ti_le_deal ?? '—'} donVi={t.ti_le_deal != null ? '%' : ''} icon={Percent} tong="vang"
          phu={t.ti_le_khach != null ? `Deal → Khách ${t.ti_le_khach}%` : null} phuMau="text-slate-500" />
      </div>
      <Khoi tieuDe="Nhân viên Lead / Deal" phu="Bấm một số để xem danh sách thẻ"
        phai={<NutCsv disabled={!d.nguoi.length} onClick={() => xuatCsv({ tenFile: `bao-cao-${ma}-nhan-vien-${ky.tu}-${ky.den}.csv`, nhanDau: 'Nhân viên',
          ds: d.nguoi, tong: t, cot: COT_CHI_SO.filter(([k]) => k !== 'gia_tri' || d.xem_tien) })} />}
        chan={<span>Người = người đang phụ trách thẻ. Tỉ lệ tính trên lead nhận trong kỳ (đã lên Deal / Khách tới nay).</span>}>
        <BangChiSo nhanDau="Nhân viên" ds={d.nguoi} tong={t} xemTien={d.xem_tien} tienMotPhan={d.tien_mot_phan} onO={moO} avatar />
      </Khoi>
      {drill && <DrillThe ma={ma} thamSo={drill.thamSo} tieuDe={drill.tieuDe} dong={() => setDrill(null)} />}
    </div>
  );
}
