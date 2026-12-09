/**
 * Kế toán — Việc cần làm (bản vẽ KT1): đợt thanh toán quá hạn (từ ke_toan_phai_thu), lắp xong chưa thu (tien_cac_du_an 290),
 * deal đã chốt chưa có hoá đơn (533). Mục "đơn mua đã nhận chưa ghi chi" chờ sổ chi (Lô 4).
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api from '../../lib/api';
import { ngayVN } from '../../lib/dinhDang';
import { tien } from '../../lib/module';
import DealChuaHoaDon from '../module/khoi/DealChuaHoaDon';

const TH = 'px-4 py-2 text-left text-[12px] font-semibold uppercase tracking-wide text-slate-500';
export const soQuaHan = (x) => Number(x.d1_30) + Number(x.d31_60) + Number(x.d61_90) + Number(x.tren_90);
export const LinkDeal = ({ x }) => <Link to={`/modules/crm?record=${x.id ?? x.deal_id}`} className="font-medium text-accent-700 hover:underline">{x.so ? `#${x.so} ` : ''}{x.tieu_de}</Link>;

function Khung({ tieuDe, so, mau = 'bg-rose-50 text-rose-700', children, rong }) {
  return (
    <section className="the mb-6 min-w-0 overflow-hidden">
      <div className="flex items-center gap-2 border-b border-slate-200 px-4 py-3">
        <h2 className="text-[15px] font-semibold">{tieuDe}</h2>
        {so != null && <span className={`so rounded-full px-2 text-[12px] font-semibold ${mau}`}>{so}</span>}</div>
      {so === 0 ? <p className="px-4 py-6 text-center text-[13px] text-slate-500">{rong}</p> : <div className="overflow-x-auto">{children}</div>}
    </section>
  );
}

export default function TabViec({ congTyId, phaiThu }) {
  const [lapXong, setLapXong] = useState(null);
  useEffect(() => {
    setLapXong(null);
    api.get('/du-an-gop/tien', { params: { cong_ty_id: congTyId } })
      .then((r) => setLapXong((r.data?.can_xu_ly || []).filter((x) => x.loai === 'lap_xong_chua_thu'))).catch(() => setLapXong([]));
  }, [congTyId]);
  const quaHan = phaiThu?.filter((x) => x.han_qua_cu).sort((a, b) => b.so_ngay_qua - a.so_ngay_qua);
  return (<>
    <Khung tieuDe="Đợt thanh toán quá hạn" so={quaHan?.length} rong="Không có đợt thanh toán nào quá hạn.">
      {!quaHan ? <div className="m-4 h-10 animate-pulse rounded bg-slate-100" /> : (
        <table className="w-full min-w-[720px] text-[13px]">
          <thead><tr><th className={TH}>Deal</th><th className={TH}>Khách</th><th className={TH}>Phụ trách</th><th className={TH}>Hạn cũ nhất</th>
            <th className={`${TH} !text-rose-600`}>Quá hạn</th><th className={`${TH} text-right`}>Số quá hạn</th></tr></thead>
          <tbody className="divide-y divide-slate-100">{quaHan.map((x) => (
            <tr key={x.id}><td className="px-4 py-2.5"><LinkDeal x={x} /></td><td className="px-4 py-2.5">{x.khach || '—'}</td>
              <td className="px-4 py-2.5 text-slate-600">{x.phu_trach || '—'}</td><td className="so px-4 py-2.5">{ngayVN(x.han_qua_cu)}</td>
              <td className="so px-4 py-2.5 font-semibold text-rose-600">{x.so_ngay_qua} ngày</td>
              <td className="so px-4 py-2.5 text-right font-semibold">{tien(soQuaHan(x))}</td></tr>))}</tbody>
        </table>)}
    </Khung>
    <Khung tieuDe="Lắp xong chưa thu đủ" so={lapXong?.length} mau="bg-accent-50 text-accent-700" rong="Không có dự án lắp xong mà còn nợ.">
      {!lapXong ? <div className="m-4 h-10 animate-pulse rounded bg-slate-100" /> : (
        <table className="w-full min-w-[560px] text-[13px]">
          <thead><tr><th className={TH}>Deal</th><th className={TH}>Phụ trách</th><th className={`${TH} text-right`}>Lắp xong được</th></tr></thead>
          <tbody className="divide-y divide-slate-100">{lapXong.map((x) => (
            <tr key={x.deal_id}><td className="px-4 py-2.5"><LinkDeal x={x} /></td><td className="px-4 py-2.5 text-slate-600">{x.nguoi || '—'}</td>
              <td className="so px-4 py-2.5 text-right">{x.so_ngay} ngày</td></tr>))}</tbody>
        </table>)}
    </Khung>
    <DealChuaHoaDon congTyId={congTyId} />
  </>);
}
