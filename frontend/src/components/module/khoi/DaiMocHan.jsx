/**
 * Dải mốc hạn ở đầu thẻ Sản xuất / Lắp đặt (dưới tiến trình): hạn cột đang đứng → xưởng xong → lấy hàng → lắp, một chỗ, đếm ngược.
 * Đỏ = đã qua, vàng = còn ≤ 2 ngày, xám = thẻ đã kết thúc. Mọi mốc tính từ ngày lắp của Kế hoạch SX & VC/LĐ ở deal (lib/keHoachSx mocHanThe).
 * Cột chưa cài số ngày trước lắp: ghi "chưa có hạn theo kế hoạch" và hạn cũ thẻ đang giữ, không đưa hạn cũ ra như hạn đúng.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import api from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { mocHanThe } from '../../../lib/keHoachSx';
import { chuHanThe } from '../../../lib/module';

const NHAN = { cot: 'Hạn cột', xong: 'Xưởng xong', lay: 'Lấy hàng', lap: 'Lắp đặt' };
const MAU = { do: 'border-rose-200 bg-rose-50 text-rose-700', vang: 'border-amber-200 bg-amber-50 text-amber-800',
  thuong: 'border-slate-200 bg-white text-slate-800', xam: 'border-slate-200 bg-slate-50 text-slate-500' };
const dem = (n) => (n === 0 ? 'hôm nay' : n > 0 ? `còn ${n} ngày` : `quá ${-n} ngày`);
const ngan = (iso) => ngayVN(iso).slice(0, 5);

export default function DaiMocHan({ the: d, module }) {
  const sx = module.ma === 'san_xuat';
  const [lenh, setLenh] = useState(null);
  useEffect(() => {
    let con = true;
    api.get(`/ban-ghi/${d.id}/lenh`).then((r) => con && setLenh(r.data)).catch(() => {});   // lỗi: dải vẫn hiện các mốc có trên thẻ
    return () => { con = false; };
  }, [d.id, d.cap_nhat_luc]);
  const cot = module.buoc?.find((b) => b.id === d.buoc_id);
  const ds = mocHanThe(d, cot, lenh, sx, homNay());
  const dl = lenh?.deal;
  return (
    <div>
      <ol className={clsx('grid grid-cols-2 gap-2', sx ? 'sm:grid-cols-4' : 'sm:grid-cols-3')} aria-label="Mốc hạn theo kế hoạch">
        {ds.map((m) => {
          const ghi = [
            m.ma === 'cot' && m.hanCu && `thẻ ghi ${ngan(m.hanCu)}`,
            m.sauHoanThien && 'sau lắp − 2',
            m.soNgay > 1 && `${m.soNgay} ngày`,
          ].filter(Boolean).join(' · ');
          const trong = m.ma === 'cot' ? 'Chưa có' : m.ma === 'xong' ? 'Chưa xếp' : m.ma === 'lay' ? (m.chuaDonVi ? 'Chưa có đơn vị' : 'Chưa đặt') : 'Chưa hẹn';
          return (
            <li key={m.ma} className={clsx('min-w-0 rounded-lg border px-3 py-1.5', !m.ngay ? 'border-dashed border-slate-300 bg-white text-slate-600'
              : MAU[m.n == null ? 'xam' : m.n < 0 ? 'do' : m.n <= 2 ? 'vang' : 'thuong'])}
              title={m.ma === 'cot' && m.chuaKeHoach ? 'Cột chưa cài số ngày trước lắp (Cài đặt → Hạn xử lý) — chưa có hạn theo kế hoạch'
                : m.sauHoanThien ? 'Xưởng xếp xong sau mốc hoàn thiện (ngày lắp − 2)' : undefined}>
              <span className="block truncate text-[11px] font-semibold uppercase tracking-wide opacity-80">{NHAN[m.ma]}{m.ma === 'cot' && m.ten && ` · ${m.ten}`}</span>
              {m.ngay ? <span className="so block text-[13px] font-semibold">{chuHanThe(m.ngay, m.gio, true)}{m.n != null && ` · ${dem(m.n)}`}</span>
                : <span className="block text-[13px]">{trong}</span>}
              {ghi && <span className={clsx('block truncate text-xs', m.sauHoanThien ? 'font-medium text-rose-700' : 'opacity-80')} title={ghi}>{ghi}</span>}
            </li>);
        })}
      </ol>
      {dl && <p className="mt-1 truncate px-1 text-xs text-slate-500" title={d.lap_rieng ? 'Đơn này có ngày lắp lần 2 riêng — Sale đổi ngày lắp đơn bán thì mốc KHÔNG dời theo' // vòng 6: 520 / 531
          : 'Mốc tính từ ngày lắp của đơn bán — Sale đổi ngày lắp thì mốc tự dời'}>
        Kế hoạch: {dl.mo_duoc ? <Link to={`/modules/crm?record=${dl.id}`} className="font-medium text-accent-700 hover:underline">Đơn bán #{dl.so}</Link>
          : <span className="font-medium">Đơn bán #{dl.so}</span>}{dl.sale && ` · ${dl.sale}`}</p>}
    </div>
  );
}
