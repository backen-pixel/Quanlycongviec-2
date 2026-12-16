/**
 * Tab Tiến độ của Chi tiết dự án (285): thanh bước của từng thẻ trong chuỗi. Chuyển cột CHỈ bằng cách mở thẻ (giữ đủ luật chặn của thẻ) —
 * đợt này trang dự án không tự gọi chuyển cột. Thẻ chỉ có tóm tắt: hiện cột đang đứng, không hiện cả pipeline của đơn vị khác.
 */
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowUpRight, Check } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { duongThe, TheoThe } from './chung';
import GanttDuAn from './GanttDuAn';

export default function TabTienDo({ d }) {
  return (<>
    <GanttDuAn d={d} />
    <TheoThe d={d}
      phai={(x) => x.mo_duoc && <Link to={duongThe(x)} className="nut nut-phu !h-9 text-[13px]"><ArrowUpRight className="size-4" aria-hidden />Mở thẻ để chuyển cột</Link>}
      tomTat={(x) => (
        <p className="flex flex-wrap items-center gap-2 text-[13px] text-slate-600">Đang ở cột <Nhan mau={x.buoc_loai === 'thang' ? 'xanh' : x.buoc_loai === 'huy' ? 'do' : 'lam'}>{x.buoc || '—'}</Nhan>
          {x.han_chot && !x.ket_thuc_luc && <span className={clsx('so', x.qua_han && 'font-semibold text-rose-600')}>{x.qua_han ? 'quá hạn' : 'hạn'} {ngayVN(x.han_chot)}</span>}
          <span className="text-slate-500">· {x.phu_trach || 'Chưa giao'} · chỉ xem được tóm tắt</span></p>)}>
      {(x) => {
        const ds = x.buoc_ds || [];
        const i = ds.findIndex((b) => b.dang);
        const viec = d.viec.filter((v) => v.ban_ghi_id === x.id);
        return (
          <>
            <ol className="flex flex-wrap gap-1.5" aria-label={`Các cột của thẻ #${x.so}`}>
              {ds.map((b, j) => (
                <li key={b.ten} aria-current={b.dang ? 'step' : undefined}
                  className={clsx('flex items-center gap-1 rounded-full border px-3 py-1.5 text-xs font-semibold',
                    b.dang ? (b.loai === 'huy' ? 'border-rose-600 bg-rose-600 text-white' : 'border-navy-900 bg-navy-900 text-white')
                      : j < i ? 'border-emerald-200 bg-emerald-50 text-emerald-800' : 'border-slate-200 bg-white text-slate-500')}>
                  {j < i && <Check className="size-3.5" aria-hidden />}{b.ten}{b.dang && <span className="sr-only"> (đang đứng)</span>}</li>))}
            </ol>
            <p className="so mt-3 flex flex-wrap gap-x-4 gap-y-1 text-xs text-slate-500">
              <span>{x.phu_trach || 'Chưa giao'}</span>
              {x.han_chot && !x.ket_thuc_luc && <span className={clsx(x.qua_han && 'font-semibold text-rose-600')}>{x.qua_han ? 'Quá hạn cột' : 'Hạn cột'} {ngayVN(x.han_chot)}</span>}
              {x.ket_thuc_luc && <span className="text-emerald-700">Đã kết thúc {ngayVN(x.ket_thuc_luc)}</span>}
              {viec.length > 0 && <span>{viec.filter((v) => v.xong).length} / {viec.length} việc xong</span>}
              {viec.some((v) => v.dang_chan) && <span className="font-semibold text-rose-600">{viec.filter((v) => v.dang_chan).length} việc đang chặn chuyển cột</span>}
            </p>
          </>);
      }}
    </TheoThe>
  </>);
}
