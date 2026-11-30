/**
 * Tổng quan dự án — khối Giao – lắp (docs/23 B2; phần giao_lap của tong_quan_erp, 288). Chỉ đọc, nhìn từ công ty bán.
 * Năm số bấm được (mở danh sách ngắn ngay trong khối): lấy hàng hôm nay / mai · lắp tuần này · cổng giao chặn · chờ xưởng (Lắp đặt tạm) ·
 * chờ nghiệm thu (đã qua ngày lắp, thẻ Lắp đặt chưa kết thúc). Dưới là từng đội lắp. Cổng chặn chỉ có / không — không lý do, không tiền.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Truck } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { DsNgan, KhungKhoi, OSo, TenDuAn } from './khoiGop';
import useTongQuanErp, { phanCua } from './useTongQuanErp';

const LOC = {
  lay: ['Lấy hàng hôm nay và ngày mai', (x) => x.lay_gan],
  lap_tuan: ['Lắp tuần này', (x) => x.lap_tuan],
  cong_chan: ['Cổng giao hàng đang chặn — deal chưa thu đủ đợt tới hạn', (x) => x.cong_chan],
  cho_xuong: ['Lắp đặt tạm — chờ xưởng bàn giao', (x) => x.cho_xuong],
  cho_nghiem_thu: ['Đã qua ngày lắp, chờ nghiệm thu', (x) => x.cho_nghiem_thu],
};

export default function KhoiGiaoLap({ congTyId }) {
  const d = phanCua(useTongQuanErp(congTyId), 'giao_lap');
  const [mo, setMo] = useState('');
  const bat = (k, so) => (so > 0 ? () => setMo((m) => (m === k ? '' : k)) : undefined);
  return (
    <KhungKhoi icon={Truck} tieuDe="Giao – lắp" to="/modules/ldvc/lich-lap" d={d}>
      {(v) => {
        const lay = v.lay_hom_nay + v.lay_ngay_mai;
        return (
          <>
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-3 lg:grid-cols-5">
              <OSo nhan="Lấy hàng hôm nay" so={v.lay_hom_nay} phu={`ngày mai ${v.lay_ngay_mai}`} onClick={bat('lay', lay)} mo={mo === 'lay'} />
              <OSo nhan="Lắp tuần này" so={v.lap_tuan} onClick={bat('lap_tuan', v.lap_tuan)} mo={mo === 'lap_tuan'} />
              <OSo nhan="Cổng chặn" so={v.cong_chan} mau={v.cong_chan > 0 ? 'text-red-700' : undefined} onClick={bat('cong_chan', v.cong_chan)} mo={mo === 'cong_chan'} />
              <OSo nhan="Chờ xưởng" so={v.cho_xuong} mau={v.cho_xuong > 0 ? 'text-amber-700' : undefined} onClick={bat('cho_xuong', v.cho_xuong)} mo={mo === 'cho_xuong'} />
              <OSo nhan="Chờ nghiệm thu" so={v.cho_nghiem_thu} mau={v.cho_nghiem_thu > 0 ? 'text-amber-700' : undefined} onClick={bat('cho_nghiem_thu', v.cho_nghiem_thu)} mo={mo === 'cho_nghiem_thu'} />
            </div>
            {mo && (
              <DsNgan tieuDe={LOC[mo][0]} ds={v.ds.filter(LOC[mo][1])}>
                {(x) => (
                  <>
                    <TenDuAn x={x} />
                    <span className="text-slate-500">
                      {[x.cong_ty, x.buoc, x.ngay_giao && `lấy hàng ${[x.gio_giao, ngayVN(x.ngay_giao)].filter(Boolean).join(' ')}`,
                        x.ngay_lap && `lắp ${ngayVN(x.ngay_lap)}${x.so_ngay_lap > 1 ? ` (${x.so_ngay_lap} ngày)` : ''}`, x.nguoi].filter(Boolean).join(' · ')}
                    </span>
                    {x.cong_chan && <Nhan mau="do">Cổng chặn</Nhan>}
                    {x.cho_xuong && <Nhan mau="vang">Chờ xưởng</Nhan>}
                    {x.mo_duoc && <Link to={`/modules/ldvc?record=${x.the_id}`} className="text-xs font-semibold text-accent-700 hover:underline">Mở thẻ</Link>}
                  </>)}
              </DsNgan>)}
            {v.doi.length > 0 && (
              <ul className="mt-3 space-y-2 border-t border-slate-100 pt-3">
                {v.doi.map((x) => (
                  <li key={x.cong_ty_id} className="flex flex-wrap items-center gap-1.5 text-[13px]">
                    <span className="font-semibold">{x.cong_ty}</span>
                    <span className="text-slate-500">đang mở <span className="so">{x.dang_mo}</span> · lấy hàng 2 ngày tới <span className="so">{x.lay_2_ngay}</span> · lắp tuần này <span className="so">{x.lap_tuan}</span></span>
                    {(x.cot || []).map((c) => <Nhan key={c.ten}>{c.ten} <span className="so">{c.so}</span></Nhan>)}
                  </li>))}
              </ul>)}
          </>);
      }}
    </KhungKhoi>
  );
}
