/**
 * Tổng quan dự án — khối Tiền (docs/23 B4; hàm tien_cac_du_an, 290). Chỉ đọc; chỉ người có quyền "Xem giá trị tiền" của deal mới có số.
 * Gộp các dự án đang chạy mà mình được xem tiền: doanh thu · đã thu · còn phải thu · đợt quá hạn · lắp xong chưa thu đủ · đợt đến hạn 7 ngày.
 * Không có quyền (null / 403) thì khối ẩn hẳn. Dự án chưa lập hoá đơn không tính là 0 đồng — ghi rõ số dự án đó. Chưa có lãi gộp (docs/22a).
 */
import { useState } from 'react';
import { Wallet } from 'lucide-react';
import { ngayVN, tienVN } from '../../../lib/dinhDang';
import { DsNgan, KhungKhoi, OSo, TenDuAn, useKhoiGop } from './khoiGop';

export default function KhoiTien({ congTyId }) {
  const d = useKhoiGop('tien', congTyId);
  const [mo, setMo] = useState(false);
  return (
    <KhungKhoi icon={Wallet} tieuDe="Tiền" d={d} phu={(v) => `${v.so_du_an} deal đang chạy, gồm cả deal có hoá đơn chưa bàn giao xưởng`}>
      {/* vòng 6 G5: 482 tính cả deal mới có hoá đơn (chưa bàn giao) — đầu trang chỉ đếm dự án đã bàn giao, nên ghi rõ để hai số không "nói khác" */}
      {(v) => (!v.so_du_an ? <p className="py-2 text-[13px] text-slate-500">Chưa có dự án đang chạy nào bạn được xem tiền.</p> : (
        <>
          <div className="grid gap-2 sm:grid-cols-3">
            <OSo nhan="Doanh thu" so={v.doanh_thu == null ? 'Chưa có' : tienVN(v.doanh_thu)} phu="hoá đơn, gồm thuế" />
            <OSo nhan="Đã thu" so={tienVN(v.da_thu)} mau="text-emerald-700" />
            <OSo nhan="Còn phải thu" so={v.con_phai_thu == null ? 'Chưa có' : tienVN(v.con_phai_thu)} mau={v.con_phai_thu > 0 ? 'text-amber-700' : undefined} />
          </div>
          <div className="mt-2 grid grid-cols-2 gap-2 sm:grid-cols-3">
            <OSo nhan="Đợt quá hạn" so={v.dot_qua_han} phu={v.dot_qua_han > 0 ? `thiếu ${tienVN(v.tien_qua_han)}` : 'đợt'} mau={v.dot_qua_han > 0 ? 'text-red-700' : undefined} />
            <OSo nhan="Lắp xong chưa thu đủ" so={v.lap_xong_chua_thu} phu="dự án" mau={v.lap_xong_chua_thu > 0 ? 'text-red-700' : undefined} />
            <OSo nhan="Đến hạn 7 ngày" so={v.ds_dot_sap_han.length} phu="đợt" onClick={v.ds_dot_sap_han.length ? () => setMo((m) => !m) : undefined} mo={mo} />
          </div>
          {mo && (
            <DsNgan tieuDe="Đợt thanh toán đến hạn 7 ngày tới" ds={v.ds_dot_sap_han}>
              {(x) => (
                <>
                  <TenDuAn x={x} />
                  <span className="text-slate-500">{x.dot} · hạn {ngayVN(x.han)}</span>
                  <span className="so font-semibold text-amber-700">còn {tienVN(x.con_thieu)}</span>
                </>)}
            </DsNgan>)}
          {v.so_chua_hoa_don > 0 && <p className="mt-3 text-xs text-slate-500">{v.so_chua_hoa_don} dự án chưa lập hoá đơn — chưa tính vào doanh thu.</p>}
        </>))}
    </KhungKhoi>
  );
}
