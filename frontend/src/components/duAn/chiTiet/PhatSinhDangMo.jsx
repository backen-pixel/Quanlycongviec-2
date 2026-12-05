/** Khối "Phát sinh đang mở (n)" của tab Điều khiển (538): phiếu còn ô mở của cả dự án, ô ở chế độ chỉ xem. 403 → ẩn khối. */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { oMo, quaHan } from '../../../lib/oPhatSinh';
import { BaoLoi } from '../../HuyHieu';
import OPhatSinh from '../../module/khoi/OPhatSinh';
import { Khoi } from './KhoiDieuKhien';

export default function PhatSinhDangMo({ dealId }) {
  const [s, setS] = useState({});
  useEffect(() => {
    let con = true; setS({});
    api.get(`/hanh-trinh/${dealId}/phat-sinh-dang-mo`).then((r) => con && setS({ ds: r.data })).catch((e) => con && setS({ loi: loiCua(e), ma: e.response?.status }));
    return () => { con = false; };
  }, [dealId]);
  if (s.ma === 403) return null;
  const hom = homNay();
  return (
    <Khoi tieuDe={`Phát sinh đang mở${s.ds ? ` (${s.ds.length})` : ''}`}>
      {s.loi ? <BaoLoi>{s.loi}</BaoLoi> : !s.ds ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" />
        : !s.ds.length ? <p className="py-3 text-[13px] text-slate-500">Không có phát sinh nào đang chờ ai.</p> : (
          <ul className="divide-y divide-slate-100">
            {s.ds.map((p) => {
              const noi = p.o.some((o) => oMo(o) && (quaHan(o, hom) || o.trang_thai === 'chua_xem'));
              return (
                <li key={p.id} className={`py-2 text-[13px] ${noi ? 'rounded-lg bg-amber-50/60 px-2' : ''}`}>
                  <div className="flex flex-wrap items-center gap-x-2">
                    <b className="text-navy-900">{p.loai}</b>
                    {p.the && <Link to={`/modules/${p.the.module}?record=${p.the.id}`} className="text-accent-700 hover:underline">{p.the.ten_module} #{p.the.so}</Link>}
                    <span className="text-xs text-slate-500">{ngayVN(p.ngay)}</span></div>
                  {p.su_co && <p className="text-slate-600">{p.su_co}</p>}
                  <OPhatSinh ds={p.o.filter(oMo)} theId={null} chiXem /></li>);
            })}
          </ul>)}
    </Khoi>
  );
}
