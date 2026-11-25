/**
 * Tab "Tổng quan tổ chức" (160, như CrmOrgOverviewReport của QLCV1) — cho người xem module ở nhiều công ty trong HST:
 * bảng công ty × lead nhận / chuyển Deal / chốt / giá trị trong kỳ, phễu Lead → Deal → Khách gộp mọi công ty, thẻ đang mở theo nhóm.
 */
import { useEffect, useState } from 'react';
import { Building2, CheckCircle2, ListChecks, UserPlus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { TEN_PIPELINE, tienGon } from '../../../lib/module';
import { BaoLoi, Nhan, TheSo } from '../../HuyHieu';
import { CotNgang } from '../../BieuDoCot';
import { Khoi } from '../Khoi';
import { BangChiSo } from './chung';

const tiLe = (a, b) => (b ? Math.round((100 * a) / b) : null);

export default function BaoCaoToChuc({ moduleId, ky }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');

  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/bao-cao-module/to-chuc', { params: { module_id: moduleId, tu: ky.tu, den: ky.den } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [moduleId, ky.tu, ky.den]);

  if (d === false) return <BaoLoi>{loi}</BaoLoi>;
  if (!d) return <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />;
  const p = d.pheu;
  const tong = { ...d.tong, ti_le_deal: tiLe(p.len_deal, p.lead_nhan), ti_le_khach: tiLe(p.len_khach, p.len_deal) };
  const moTheoNhom = Object.entries(d.dang_mo_theo_nhom);

  return (
    <div className="space-y-6">
      <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Công ty" so={d.cong_ty.length} icon={Building2} tong="tim" />
        <TheSo nhan="Lead nhận" so={tong.lead_nhan} icon={UserPlus} tong="lam" phu={`${tong.chuyen_deal} chuyển Deal`} phuMau="text-slate-500" />
        <TheSo nhan="Đã chốt" so={tong.chot} icon={CheckCircle2} tong="xanh"
          phu={d.xem_tien && tong.gia_tri != null ? `${tienGon(tong.gia_tri)} đ${d.tien_mot_phan ? ' (một phần)' : ''}` : null} />
        <TheSo nhan="Đang mở" so={tong.dang_mo} icon={ListChecks} tong="vang" />
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <Khoi tieuDe="Phễu Lead → Deal → Khách" phu="Lead nhận trong kỳ, mọi công ty">
          <CotNgang tieuDe="Phễu Lead → Deal → Khách" donVi="thẻ" ds={[
            { ten: 'Lead nhận', so: p.lead_nhan },
            { ten: `Đã lên Deal${tong.ti_le_deal != null ? ` (${tong.ti_le_deal}%)` : ''}`, so: p.len_deal },
            { ten: `Đã lên Khách${tong.ti_le_khach != null ? ` (${tong.ti_le_khach}%)` : ''}`, so: p.len_khach },
          ]} />
        </Khoi>
        <Khoi tieuDe="Đang mở theo nhóm" phu="Thẻ chưa kết thúc, hiện tại">
          {moTheoNhom.length
            ? <ul className="divide-y divide-slate-100 text-[13px]">{moTheoNhom.map(([n, so]) => (
                <li key={n} className="flex items-center justify-between py-2.5"><Nhan mau={n === 'deal' ? 'lam' : n === 'khach' ? 'xanh' : 'xam'}>{TEN_PIPELINE[n] || 'Khác'}</Nhan>
                  <span className="so font-semibold">{so}</span></li>))}</ul>
            : <p className="py-6 text-center text-[13px] text-slate-500">Không có thẻ nào đang mở.</p>}
        </Khoi>
      </div>

      <Khoi tieuDe="Theo công ty" phu={`${d.cong_ty.length} công ty bạn được xem`}
        chan={<span>Chỉ đếm thẻ bạn được xem ở từng công ty. Đổi công ty ở thanh trên cùng để xem chi tiết từng nơi.</span>}>
        <BangChiSo nhanDau="Công ty" ds={d.cong_ty} tong={tong} xemTien={d.xem_tien} tienMotPhan={d.tien_mot_phan} />
      </Khoi>
    </div>
  );
}
