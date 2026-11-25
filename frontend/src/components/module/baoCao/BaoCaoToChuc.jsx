/**
 * Tab "Tổng quan tổ chức" (160, như CrmOrgOverviewReport của QLCV1) — cho người xem module ở nhiều công ty trong HST:
 * bảng công ty × lead nhận / chuyển Deal / chốt / giá trị trong kỳ, phễu Lead → Deal → Khách gộp mọi công ty, thẻ đang mở theo nhóm.
 */
import { useEffect, useRef, useState } from 'react';
import { Building2, CheckCircle2, ListChecks, UserPlus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { TEN_PIPELINE, tienGon } from '../../../lib/module';
import { BaoLoi, Nhan, TheSo } from '../../HuyHieu';
import { CotNgang } from '../../BieuDoCot';
import { Khoi } from '../Khoi';
import { BangChiSo, COT_CHI_SO, DrillThe } from './chung';
import { NutCsv, xuatCsv } from './BangNhom';

const tiLe = (a, b) => (b ? Math.round((100 * a) / b) : null);

export default function BaoCaoToChuc({ ma, moduleId, ky }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [ct, setCt] = useState(null);   // công ty đang drill (dòng bảng)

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

      <Khoi tieuDe="Theo công ty" phu={`${d.cong_ty.length} công ty bạn được xem · bấm tên công ty để xem theo khu vực`}
        phai={<NutCsv disabled={!d.cong_ty.length} onClick={() => xuatCsv({ tenFile: `bao-cao-${ma}-to-chuc-${ky.tu}-${ky.den}.csv`, nhanDau: 'Công ty',
          ds: d.cong_ty, tong, cot: cotCsv(d.xem_tien) })} />}
        chan={<span>Chỉ đếm thẻ bạn được xem ở từng công ty.</span>}>
        <BangChiSo nhanDau="Công ty" ds={d.cong_ty} tong={tong} xemTien={d.xem_tien} tienMotPhan={d.tien_mot_phan} onDong={setCt} />
      </Khoi>
      {ct && <TheoKhuVuc key={ct.id} ma={ma} ct={ct} moduleId={moduleId} ky={ky} dong={() => setCt(null)} />}
    </div>
  );
}

// cột CSV = cột bảng chỉ số (tỉ lệ / giá trị như bảng), giá trị chỉ khi được xem tiền
const cotCsv = (xemTien) => COT_CHI_SO.filter(([k]) => k !== 'gia_tri' || xemTien);

/** Drill một công ty (200): bảng theo khu vực của thẻ; bấm số → danh sách thẻ của ô đó. */
function TheoKhuVuc({ ma, ct, moduleId, ky, dong }) {
  const { congTy, chonCongTy } = useAuth();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [drill, setDrill] = useState(null);
  const khoi = useRef(null);
  useEffect(() => { khoi.current?.scrollIntoView({ behavior: 'smooth', block: 'start' }); }, []);
  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/bao-cao-module/khu-vuc', { params: { cong_ty_id: ct.id, module_id: moduleId, tu: ky.tu, den: ky.den } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [ct.id, moduleId, ky.tu, ky.den]);
  const moO = (dong2, k) => setDrill({
    tieuDe: `${COT_CHI_SO.find(([x]) => x === k)[1]} — ${ct.ten}${dong2 ? ` · ${dong2.ten}` : ''}`,
    thamSo: { cong_ty_id: ct.id, module_id: moduleId, tu: ky.tu, den: ky.den, chi_so: k, ...(dong2 && { khu_vuc: dong2.id ?? 'chua_co' }) },
  });
  // thẻ ở công ty khác công ty đang chọn: đổi công ty trước khi mở để trang module tải đúng chỗ
  const onMo = () => { if (ct.id !== congTy.id) chonCongTy(ct.id); };
  return (
    <div ref={khoi} className="scroll-mt-4">
      <Khoi tieuDe={`Theo khu vực — ${ct.ten}`} phu="Bấm một số để xem danh sách thẻ"
        phai={<span className="flex gap-2">
          {d && <NutCsv disabled={!d.khu_vuc.length} onClick={() => xuatCsv({ tenFile: `bao-cao-${ma}-khu-vuc-${ct.ten}-${ky.tu}-${ky.den}.csv`, nhanDau: 'Khu vực',
            ds: d.khu_vuc, tong: d.tong, cot: cotCsv(d.xem_tien) })} />}
          <button type="button" onClick={dong} className="nut nut-phu !h-9" aria-label="Đóng bảng theo khu vực"><X className="size-4" aria-hidden /></button>
        </span>}
        chan={<span>Khu vực = khu vực đang gắn trên thẻ.</span>}>
        {d === false && <BaoLoi>{loi}</BaoLoi>}
        {d === null && <div className="h-40 animate-pulse rounded-lg bg-slate-100" />}
        {d && <BangChiSo nhanDau="Khu vực" ds={d.khu_vuc} tong={d.tong} xemTien={d.xem_tien} tienMotPhan={d.tien_mot_phan} onO={moO} />}
      </Khoi>
      {drill && <DrillThe ma={ma} thamSo={drill.thamSo} tieuDe={drill.tieuDe} dong={() => setDrill(null)} onMo={onMo} />}
    </div>
  );
}
