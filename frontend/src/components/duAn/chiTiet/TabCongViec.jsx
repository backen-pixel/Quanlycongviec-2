/**
 * Tab Công việc và tab Phát sinh của Chi tiết dự án (285). Chỉ đọc — thêm / sửa việc làm trong thẻ.
 *   Công việc: gom theo khối Deal / Sản xuất / Lắp đặt, đếm xong / tổng; việc đang chặn chuyển cột và quá hạn lên đầu.
 *   Phát sinh: việc phát sinh + sổ phát sinh của các thẻ mình xem được; có phí chỉ hiện nhãn, không hiện số tiền.
 */
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CheckCircle2, Circle } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { TenThe, TheoThe, TRONG } from './chung';

const quaHan = (v, hom) => !v.xong && !!v.han && v.han < hom;

export function TabCongViec({ d }) {
  const hom = homNay();
  const cua = (x) => d.viec.filter((v) => v.ban_ghi_id === x.id);
  // chưa xong trước; trong đó đang chặn → quá hạn → hạn gần
  const xep = (a, b) => (a.xong - b.xong) || (b.dang_chan - a.dang_chan) || (quaHan(b, hom) - quaHan(a, hom)) || (a.han || '9').localeCompare(b.han || '9');
  return (
    <TheoThe d={d} gi="công việc" phai={(x) => { const ds = cua(x); return ds.length > 0 && <span className="so font-semibold">{ds.filter((v) => v.xong).length} / {ds.length} việc xong</span>; }}>
      {(x) => {
        const ds = cua(x).sort(xep);
        if (!ds.length) return <p className="py-3 text-[13px] text-slate-500">Thẻ này chưa có việc nào. Mở thẻ, tab Công việc để thêm.</p>;
        return (
          <ul className="divide-y divide-slate-100">
            {ds.map((v) => (
              <li key={v.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2 text-[13px]">
                {v.xong ? <CheckCircle2 className="size-4 shrink-0 text-emerald-600" aria-label="Đã xong" /> : <Circle className="size-4 shrink-0 text-slate-400" aria-label="Chưa xong" />}
                <span className={clsx('min-w-0 flex-1 basis-48', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</span>
                {v.dang_chan && <Nhan mau="do">Đang chặn chuyển cột</Nhan>}
                {v.phat_sinh && <Nhan mau="vang">Phát sinh</Nhan>}
                <span className="text-slate-600">{v.nguoi_lam || 'Chưa giao'}</span>
                {v.han && <span className={clsx('so', quaHan(v, hom) ? 'font-semibold text-rose-600' : 'text-slate-500')}>{quaHan(v, hom) ? 'Quá hạn ' : 'Hạn '}{ngayVN(v.han)}{v.han_gio && ` ${v.han_gio}`}</span>}
              </li>))}
          </ul>);
      }}
    </TheoThe>
  );
}

const NGUON = { khach: 'Khách', noi_bo: 'Nội bộ', ben_thu_ba: 'Bên thứ ba' };

export function TabPhatSinh({ d }) {
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  if (!d.phat_sinh.length) {
    return <p className={TRONG}>Chưa có phát sinh nào trên các thẻ bạn xem được. Tạo phát sinh ở <Link to="/projects/changes" className="text-accent-700 hover:underline">Dự án → Quản lý phát sinh</Link>.</p>;
  }
  return (
    <section className="the p-4 sm:p-5">
      <ul className="divide-y divide-slate-100">
        {d.phat_sinh.map((p) => (
          <li key={`${p.kieu}-${p.id}`} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2.5 text-[13px]">
            <span className="min-w-0 flex-1 basis-56">
              <span className={clsx('block font-medium', p.kieu === 'viec' && p.xong && 'text-slate-500 line-through')}>{p.tieu_de}</span>
              <span className="block truncate text-xs text-slate-500"><TenThe x={the.get(p.ban_ghi_id)} /> · {the.get(p.ban_ghi_id).cong_ty}{p.ghi_chu && ` · ${p.ghi_chu}`}</span>
            </span>
            {p.loai && p.loai !== p.tieu_de && <Nhan>{p.loai}</Nhan>}
            <Nhan mau={p.co_phi ? 'vang' : 'xam'}>{p.co_phi ? 'Có phí' : 'Không phí'}</Nhan>
            {p.nguon && <span className="text-slate-600">Nguồn: {NGUON[p.nguon] || p.nguon}</span>}
            <span className="text-slate-600">{p.nguoi || 'Chưa giao'}</span>
            {p.han && <span className="so text-slate-500">{ngayVN(p.han)}</span>}
            {p.kieu === 'so' ? <Nhan mau="lam">Đã ghi sổ</Nhan> : <Nhan mau={p.xong ? 'xanh' : 'vang'}>{p.xong ? 'Đã xong' : 'Đang xử lý'}</Nhan>}
          </li>))}
      </ul>
    </section>
  );
}
