/**
 * Sổ điểm KPI của thẻ (202): sự kiện, người được điểm, điểm, lúc. Ẩn khi module chưa có quy tắc KPI đang dùng, thẻ chưa có điểm,
 * hoặc người xem không có quyền (DB kiểm như trang KPI: xem được module + thấy được thẻ).
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { Trophy } from 'lucide-react';
import api from '../../../lib/api';
import { gioNgayVN } from '../../../lib/dinhDang';
import { TIEU_DE_KHOI } from '../Khoi';
import { soDiem, TEN_SU_KIEN } from '../kpi/kpi';

export default function KhoiKpi({ id, lanTai }) {
  const [ds, setDs] = useState([]);
  useEffect(() => {
    let bo = false;
    api.get('/kpi/so-diem-the', { params: { ban_ghi_id: id } })
      .then((r) => { if (!bo) setDs(r.data?.bat ? r.data.dong : []); }).catch(() => { if (!bo) setDs([]); });
    return () => { bo = true; };
  }, [id, lanTai]);
  if (!ds.length) return null;
  const tong = ds.reduce((a, x) => a + Number(x.diem), 0);
  return (
    <div className="the p-5">
      <h3 className={clsx(TIEU_DE_KHOI, 'mb-3')}><Trophy aria-hidden />Điểm KPI
        <span className="so ml-auto text-[13px] font-semibold text-slate-500">Tổng {tong > 0 ? '+' : ''}{soDiem(tong)}</span></h3>
      <ul className="divide-y divide-slate-100 text-[13px]">
        {ds.map((x, i) => (
          <li key={i} className="flex flex-wrap items-center gap-x-3 gap-y-0.5 py-2">
            <span className="min-w-0 flex-1">{TEN_SU_KIEN[x.su_kien] || x.su_kien}{x.buoc && <span className="text-slate-500"> · {x.buoc}</span>}
              <span className="block text-xs text-slate-500">{x.nguoi} · <span className="so">{gioNgayVN(x.luc)}</span></span></span>
            <span className={clsx('so font-semibold', Number(x.diem) < 0 && 'text-rose-600')}>{Number(x.diem) > 0 ? '+' : ''}{soDiem(x.diem)}</span>
          </li>))}
      </ul>
    </div>
  );
}
