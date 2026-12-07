/**
 * Tổng quan dự án — khối Vật tư – Mua hàng – Kho (docs/23 B3; hàm tong_quan_vat_tu, 289). Chỉ đọc.
 * Ba số: yêu cầu chờ mua · đơn mua trễ hẹn giao · dự án thiếu vật tư sát ngày hoàn thiện. Bấm hai số sau mở danh sách ngắn ngay trong khối.
 * Số nào người xem không có quyền thì không vẽ; không có quyền với cả khối (null / 403) thì khối ẩn hẳn. Không có giá, không có tiền.
 */
import { useState } from 'react';
import { ShoppingCart } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { conNgay, DsNgan, KhungKhoi, OSo, TenDuAn, useKhoiGop } from './khoiGop';

export default function KhoiVatTu({ congTyId }) {
  const d = useKhoiGop('vat-tu', congTyId);
  const [mo, setMo] = useState('');
  const bat = (k) => () => setMo((m) => (m === k ? '' : k));
  return (
    <KhungKhoi icon={ShoppingCart} tieuDe="Vật tư – Mua hàng" to="/purchasing" d={d}>
      {(v) => (
        <>
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
            <OSo nhan="Chờ mua" so={v.cho_mua} phu="yêu cầu" mau={v.cho_mua > 0 ? 'text-amber-700' : undefined} />
            <OSo nhan="Đơn mua trễ" so={v.don_mua_tre} phu="quá hẹn giao" mau={v.don_mua_tre > 0 ? 'text-red-700' : undefined}
              onClick={v.don_mua_tre > 0 ? bat('don') : undefined} mo={mo === 'don'} />
            <OSo nhan="Thiếu vật tư" so={v.thieu_vat_tu} phu="dự án sát ngày" mau={v.thieu_vat_tu > 0 ? 'text-red-700' : undefined}
              onClick={v.thieu_vat_tu > 0 ? bat('thieu') : undefined} mo={mo === 'thieu'} />
          </div>
          {mo === 'don' && (
            <DsNgan tieuDe="Đơn mua trễ hẹn giao" ds={v.ds_don_mua_tre}>
              {(x) => (
                <>
                  <span className="so font-semibold">{x.ma}</span>
                  <TenDuAn x={x} mo={x.xem_du_an} />
                  <span className="text-slate-500">{[x.ncc, `hẹn ${ngayVN(x.ngay_hen_giao)}`].filter(Boolean).join(' · ')}</span>
                  <Nhan mau="do">Trễ {x.so_ngay} ngày</Nhan>
                </>)}
            </DsNgan>)}
          {mo === 'thieu' && (
            <DsNgan tieuDe="Dự án còn vật tư chưa về" ds={v.ds_thieu_vat_tu}>
              {(x) => (
                <>
                  <TenDuAn x={x} mo={x.xem_du_an} />
                  <span className="text-slate-500">{[x.xuong, `${x.so_yeu_cau} vật tư`, `hoàn thiện ${ngayVN(x.han)}`].filter(Boolean).join(' · ')}</span>
                  <Nhan mau={x.so_ngay < 0 ? 'do' : 'vang'}>{conNgay(x.so_ngay)}</Nhan>
                </>)}
            </DsNgan>)}
          {(v.bi_an || v.duoi_muc_ton == null) && (
            <p className="mt-3 text-xs text-slate-500">
              {[v.bi_an && 'Còn vật tư ở công ty khác bạn không xem được.', v.duoi_muc_ton == null && 'Kho chưa đặt mức tồn tối thiểu.'].filter(Boolean).join(' ')}
            </p>)}
        </>)}
    </KhungKhoi>
  );
}
