/**
 * Tab "Rủi ro" của Báo cáo (160, như báo cáo rủi ro Lead/Deal + CrmSlaWatchlist của QLCV1) — số liệu hiện tại, không theo kỳ:
 * thẻ đứng lâu ở một giai đoạn (quá hạn giai đoạn 054, giai đoạn không đặt hạn thì quá N ngày), deal sắp / đã quá hạn xếp theo giá trị,
 * thẻ chưa giao, lead chưa liên hệ. Lọc (HopLoc): công ty trong HST, khu vực, người, ngưỡng.
 */
import { useEffect, useMemo, useState } from 'react';
import { AlertTriangle, Clock, PhoneOff, UserX } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { tienGon } from '../../../lib/module';
import { homNay, ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, Nhan, TheSo } from '../../HuyHieu';
import HopLoc from '../../HopLoc';
import { Khoi } from '../Khoi';
import { BangThe } from './chung';
import { NutCsv, xuatCsv } from './BangNhom';

const PHAN = ['dung_lau', 'deal_sap_han', 'chua_giao', 'chua_lien_he'];
const TEN_PHAN = { dung_lau: 'Đứng lâu', deal_sap_han: 'Deal sắp / quá hạn', chua_giao: 'Chưa giao', chua_lien_he: 'Lead chưa liên hệ' };
const MAC_DINH = { kv: '', nguoi: '', dung: 14, sap: 3, giaTri: '' };

export default function BaoCaoRuiRo({ ma, moduleId, dsCongTy }) {
  const { congTy, chonCongTy } = useAuth();
  const [ct, setCt] = useState(congTy.id);
  const [loc, setLoc] = useState(MAC_DINH);
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const datLoc = (x) => setLoc((c) => ({ ...c, ...x }));
  const dung = Math.min(365, Math.max(1, Number(loc.dung) || 14));
  const sap = Math.min(60, Math.max(0, Number(loc.sap) || 0));
  const giaTri = Math.max(0, Number(loc.giaTri) || 0);

  useEffect(() => {
    let bo = false;
    setD(null); setLoi('');
    api.get('/bao-cao-module/rui-ro', { params: { cong_ty_id: ct, module_id: moduleId, dung_ngay: dung, sap, gia_tri_tu: giaTri } })
      .then((r) => { if (!bo) setD(r.data); }).catch((e) => { if (!bo) { setD(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [ct, moduleId, dung, sap, giaTri]);

  // lựa chọn khu vực / người lấy từ chính các thẻ rủi ro trả về
  const [dsKv, dsNguoi] = useMemo(() => {
    const kv = new Map(); const ng = new Map();
    for (const p of PHAN) for (const b of d?.[p] || []) { if (b.khu_vuc_id) kv.set(b.khu_vuc_id, b.khu_vuc); if (b.phu_trach_id) ng.set(b.phu_trach_id, b.phu_trach); }
    return [[...kv], [...ng]];
  }, [d]);
  const loc1 = (ds) => (ds || []).filter((b) => (!loc.kv || b.khu_vuc_id === loc.kv) && (!loc.nguoi || b.phu_trach_id === loc.nguoi));
  const ds = Object.fromEntries(PHAN.map((p) => [p, loc1(d?.[p])]));

  const tenCt = dsCongTy.find((c) => c.id === ct)?.ten;
  const chip = [
    ...(ct !== congTy.id ? [{ khoa: 'ct', nhan: `Công ty: ${tenCt}`, bo: () => setCt(congTy.id) }] : []),
    ...(loc.kv ? [{ khoa: 'kv', nhan: `Khu vực: ${dsKv.find(([k]) => k === loc.kv)?.[1] || '…'}`, bo: () => datLoc({ kv: '' }) }] : []),
    ...(loc.nguoi ? [{ khoa: 'nguoi', nhan: `Người: ${dsNguoi.find(([k]) => k === loc.nguoi)?.[1] || '…'}`, bo: () => datLoc({ nguoi: '' }) }] : []),
    ...(dung !== 14 ? [{ khoa: 'dung', nhan: `Đứng yên > ${dung} ngày`, bo: () => datLoc({ dung: 14 }) }] : []),
    ...(sap !== 3 ? [{ khoa: 'sap', nhan: `Sắp hạn ${sap} ngày`, bo: () => datLoc({ sap: 3 }) }] : []),
    ...(giaTri ? [{ khoa: 'gt', nhan: `Deal từ ${tienGon(giaTri)} đ`, bo: () => datLoc({ giaTri: '' }) }] : []),
  ];
  // thẻ ở công ty khác công ty đang chọn: đổi công ty trước khi mở để trang module tải đúng chỗ
  const onMo = () => { if (ct !== congTy.id) chonCongTy(ct); };
  const tienDeal = (b) => (b.gia_tri != null ? <span className="font-semibold text-emerald-700">{tienGon(b.gia_tri)} đ</span> : '—');

  const csv = () => xuatCsv({
    tenFile: `bao-cao-${ma}-rui-ro-${homNay()}.csv`, nhanDau: 'Nhóm', ten: (b) => TEN_PHAN[b.phan],
    ds: PHAN.flatMap((p) => ds[p].map((b) => ({ ...b, phan: p }))),
    cot: [['so', 'Số'], ['tieu_de', 'Thẻ'], ['khu_vuc', 'Khu vực'], ['buoc', 'Giai đoạn'], ['phu_trach', 'Phụ trách'],
      [(b) => (b.tao_luc ? ngayCuaLuc(b.tao_luc) : ''), 'Tạo ngày'], ['so_ngay', 'Ngày ở giai đoạn'], [(b) => (b.han ? ngayVN(b.han) : ''), 'Hạn'],
      ...(d?.xem_tien ? [['gia_tri', 'Giá trị']] : [])],
  });

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-2">
      <HopLoc khoa="bao-cao-rui-ro" tieuDe="Bộ lọc" chip={chip} onXoa={() => { setCt(congTy.id); setLoc(MAC_DINH); }}>
        {dsCongTy.length > 1 && (
          <label className="block"><span className="nhan-truong">Công ty</span>
            <select className="o-nhap w-full" value={ct} onChange={(e) => { setCt(e.target.value); datLoc({ kv: '', nguoi: '' }); }}>
              {dsCongTy.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}
            </select></label>)}
        <label className="block"><span className="nhan-truong">Khu vực của thẻ</span>
          <select className="o-nhap w-full" value={loc.kv} onChange={(e) => datLoc({ kv: e.target.value })}>
            <option value="">Tất cả khu vực</option>
            {dsKv.map(([k, t]) => <option key={k} value={k}>{t}</option>)}
          </select></label>
        <label className="block"><span className="nhan-truong">Người phụ trách</span>
          <select className="o-nhap w-full" value={loc.nguoi} onChange={(e) => datLoc({ nguoi: e.target.value })}>
            <option value="">Mọi người</option>
            {dsNguoi.map(([k, t]) => <option key={k} value={k}>{t}</option>)}
          </select></label>
        <div className="grid grid-cols-2 gap-3">
          <label className="block"><span className="nhan-truong">Đứng yên quá (ngày)</span>
            <input type="number" min={1} max={365} className="o-nhap so w-full" value={loc.dung} onChange={(e) => datLoc({ dung: e.target.value })} /></label>
          <label className="block"><span className="nhan-truong">Sắp hạn trong (ngày)</span>
            <input type="number" min={0} max={60} className="o-nhap so w-full" value={loc.sap} onChange={(e) => datLoc({ sap: e.target.value })} /></label>
        </div>
        {d?.xem_tien && (
          <label className="block"><span className="nhan-truong">Deal giá trị từ (đồng)</span>
            <input type="number" min={0} step={1000000} className="o-nhap so w-full" placeholder="Mọi giá trị" value={loc.giaTri} onChange={(e) => datLoc({ giaTri: e.target.value })} /></label>)}
        <p className="text-xs text-slate-500">Giai đoạn có đặt hạn (Cài đặt → Giai đoạn) dùng hạn đó; giai đoạn không đặt hạn dùng số ngày đứng yên ở trên.</p>
      </HopLoc>
      {d && <NutCsv disabled={!PHAN.some((p) => ds[p].length)} onClick={csv} />}
      </div>

      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <>
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
            <TheSo nhan="Đứng lâu" so={ds.dung_lau.length} icon={Clock} tong="vang" />
            <TheSo nhan="Deal sắp / quá hạn" so={ds.deal_sap_han.length} icon={AlertTriangle} tong="do" />
            <TheSo nhan="Chưa giao" so={ds.chua_giao.length} icon={UserX} tong="tim" />
            <TheSo nhan="Lead chưa liên hệ" so={ds.chua_lien_he.length} icon={PhoneOff} tong="lam" />
          </div>
          <Khoi tieuDe="Đứng lâu ở một giai đoạn" phu="Quá hạn giai đoạn hoặc quá số ngày đứng yên">
            <BangThe ma={ma} ds={ds.dung_lau} onMo={onMo} trong="Không có thẻ nào đứng quá ngưỡng."
              them={[['Ở giai đoạn', (b) => <Nhan mau="do"><span className="so">{b.so_ngay} ngày</span></Nhan>], ['Ngưỡng', (b) => `${b.nguong} ngày`]]} />
          </Khoi>
          <Khoi tieuDe="Deal sắp hoặc đã quá hạn" phu={`Hạn trong ${sap} ngày tới, giá trị lớn trước`}>
            <BangThe ma={ma} ds={ds.deal_sap_han} onMo={onMo} trong="Không có deal nào sắp hạn."
              them={[['Hạn', (b) => (b.han < homNay() ? <Nhan mau="do">{ngayVN(b.han)}</Nhan> : ngayVN(b.han))],
                ...(d.xem_tien ? [['Giá trị', tienDeal]] : [])]} />
          </Khoi>
          <div className="grid gap-6 xl:grid-cols-2">
            <Khoi tieuDe="Thẻ chưa giao" phu="Đang mở, chưa có người phụ trách">
              <BangThe ma={ma} ds={ds.chua_giao} onMo={onMo} trong="Thẻ nào cũng đã có người phụ trách." them={[['Tạo ngày', (b) => ngayCuaLuc(b.tao_luc)]]} />
            </Khoi>
            <Khoi tieuDe="Lead chưa liên hệ" phu="Quá 24 giờ: chưa bình luận, chưa xong việc, chưa đổi giai đoạn">
              <BangThe ma={ma} ds={ds.chua_lien_he} onMo={onMo} trong="Lead nào cũng đã được liên hệ." them={[['Tạo ngày', (b) => ngayCuaLuc(b.tao_luc)]]} />
            </Khoi>
          </div>
        </>
      )}
    </div>
  );
}
