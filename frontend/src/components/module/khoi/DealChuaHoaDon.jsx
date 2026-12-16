/**
 * 533 (thử vai vòng 6, việc 3): deal đã chốt (cột thắng của Deal hoặc đã sang Khách) mà chưa có hoá đơn — kế toán / Sale biết còn deal chưa lập.
 * Chỉ deal mình được xem tiền (SQL lọc). Không có số tiền.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';

export default function DealChuaHoaDon({ congTyId }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    setDs(null); setLoi('');
    api.get('/chung-tu/deal-chua-hoa-don', { params: { cong_ty_id: congTyId } }).then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [congTyId]);
  return (
    <section className="the mt-6 min-w-0 overflow-hidden" data-huong-dan="deal-chua-hoa-don">
      <div className="border-b border-slate-200 px-4 py-3">
        <h2 className="text-[15px] font-semibold">Deal đã chốt chưa có hoá đơn{ds?.length ? ` (${ds.length})` : ''}</h2>
        <p className="text-xs text-slate-500">Lập hoá đơn từ khối "Báo giá · Đơn · Hoá đơn" trên thẻ.</p></div>
      <BaoLoi>{loi}</BaoLoi>
      {!ds ? <div className="m-4 h-10 animate-pulse rounded bg-slate-100" />
        : !ds.length ? <p className="px-4 py-6 text-center text-[13px] text-slate-500">Deal đã chốt nào cũng đã có hoá đơn.</p> : (
          <ul className="divide-y divide-slate-100 text-[13px]">{ds.map((x) => (
            <li key={x.id} className="flex flex-wrap items-baseline gap-x-3 gap-y-0.5 px-4 py-2.5">
              <Link to={`/modules/crm?record=${x.id}`} className="font-semibold text-accent-700 hover:underline">#{x.so} {x.tieu_de}</Link>
              {x.khach && <span>{x.khach}</span>}
              <span className="text-slate-500">{x.cot}{x.phu_trach && ` · ${x.phu_trach}`}{x.chot_luc && ` · từ ${ngayVN(x.chot_luc)}`}</span>
            </li>))}</ul>)}
    </section>
  );
}
