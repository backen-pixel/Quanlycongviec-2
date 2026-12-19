/**
 * "Kho của đơn này" ở tab Vật tư – Tiền (622, docs/36 D4 Q4.1). Chỉ xem: mỗi dòng (thẻ, hàng, kho) — đã nhận vào kho (đơn mua theo yêu cầu
 * của thẻ) và đã xuất cho thẻ. Còn = nhận − xuất khi có nhận (hàng xuất từ tồn chung thì không có số nhận → không tính còn).
 * Chỉ thẻ mình xem đủ (CSDL lọc); không giá. Lỗi (CSDL chưa có 622) → câu trung tính, không chặn tab.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api from '../../../lib/api';
import { ngayCuaLuc } from '../../../lib/dinhDang';
import { TRONG } from './chung';

const so = (n) => Number(n).toLocaleString('vi-VN');

export default function KhoDon({ d }) {
  const [ds, setDs] = useState(null);
  useEffect(() => {
    let con = true; setDs(null);
    api.get(`/du-an/${d.deal.id}/kho`).then((r) => con && setDs(r.data)).catch(() => con && setDs(false));
    return () => { con = false; };
  }, [d.deal.id]);
  if (ds === null) return <div className="h-24 animate-pulse rounded-xl bg-slate-100" />;
  if (ds === false) return <p className={TRONG}>Chưa xem được kho của đơn này.</p>;
  if (!ds.length) return <p className={TRONG}>Chưa có hàng nhận vào kho hay xuất kho cho đơn này. <Link to="/inventory?tab=nhan" className="font-semibold text-accent-700 hover:underline">Kho chờ nhận</Link></p>;
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  return (
    <div className="the overflow-x-auto">
      <table className="w-full min-w-[40rem] text-[13px]">
        <thead className="bg-slate-50 text-left text-xs text-slate-500">
          <tr>{['Hàng', 'Kho', 'Thẻ', 'Nhận vào', 'Xuất cho đơn', 'Còn trong kho', 'Mới nhất'].map((t, i) => <th key={t} className={`px-3 py-2 font-semibold ${i >= 3 && i <= 5 ? 'text-right' : ''}`}>{t}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((x) => {
            const t = the.get(x.the);
            const con = Number(x.nhap) > 0 ? Number(x.nhap) - Number(x.xuat) : null;
            return (
              <tr key={`${x.the}:${x.hang}:${x.kho}`}>
                <td className="px-3 py-2 font-medium text-navy-900">{x.hang}</td>
                <td className="px-3 py-2 text-slate-600">{x.kho}</td>
                <td className="px-3 py-2 text-slate-600">{t ? `${t.module} #${t.so}` : '—'}</td>
                <td className="so px-3 py-2 text-right">{Number(x.nhap) ? `${so(x.nhap)} ${x.don_vi}` : '—'}</td>
                <td className="so px-3 py-2 text-right">{Number(x.xuat) ? `${so(x.xuat)} ${x.don_vi}` : '—'}</td>
                <td className={`so px-3 py-2 text-right ${con < 0 ? 'text-rose-600' : ''}`}>{con == null ? '—' : `${so(con)} ${x.don_vi}`}</td>
                <td className="so px-3 py-2 text-slate-500">{x.moi_nhat ? ngayCuaLuc(x.moi_nhat) : '—'}</td>
              </tr>);
          })}
        </tbody>
      </table>
    </div>
  );
}
