/**
 * A3 — "Cần xử lý hôm nay" của trang Tổng quan dự án (287, docs/23): hàng đợi du_an_can_xu_ly đã xếp mức gấp.
 * Mỗi dòng: việc gì · dự án · phần nào · ai đang giữ. Tên dự án mở trang dự án; chữ "Mở thẻ" bên phải mở đúng thẻ gây ra dòng
 * (chỉ hiện khi mở được thẻ đó; không thì bấm tên dự án — docs/30 bỏ nút "Mở dự án" trùng với tên). Nút Nhắc (404) gửi thông báo cho người đang giữ thẻ (nhac_chuoi — Sale nhắc được thẻ công ty khác của deal mình). Không có tiền.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { ListChecks } from 'lucide-react';
import { PHAN, duongMo, nhanCanXuLy } from '../../lib/duAn';
import { BaoLoi, Nhan } from '../HuyHieu';
import { NutNhac } from './HopNhac';

const GON = 8;

export default function CanXuLy({ ds, loi }) {
  const [het, setHet] = useState(false);
  return (
    <section className="the mb-4 min-w-0 p-4" aria-label="Cần xử lý hôm nay">
      <h2 className="mb-2 flex items-center gap-2 text-lg font-semibold"><ListChecks className="size-5 text-accent-600" aria-hidden />Cần xử lý hôm nay
        {ds?.length > 0 && <span className="so rounded-full bg-slate-100 px-2 text-[13px] text-slate-600">{ds.length}</span>}</h2>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-40 animate-pulse rounded-lg bg-slate-100" />
        : !ds.length ? !loi && <p className="py-6 text-center text-[13px] text-slate-500">Không có việc nào cần xử lý — chưa dự án nào trễ, chờ quá lâu hay có phát sinh quá hạn.</p>
          : <>
            {/* điện thoại chỉ 3 dòng đầu để danh sách dự án ngay bên dưới còn thấy được */}
            <ul className={clsx('divide-y divide-slate-100', !het && 'max-md:[&>li:nth-child(n+4)]:hidden')}>
              {(het ? ds : ds.slice(0, GON)).map((r, i) => {
                const [chu, mau] = nhanCanXuLy(r); const duong = duongMo(r);
                return (
                  <li key={`${r.loai}-${r.the_id}-${i}`} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2 text-[13px]">
                    <div className="min-w-0 flex-1 max-sm:basis-full">
                      <div className="flex flex-wrap items-center gap-x-2 gap-y-1"><Nhan mau={mau}>{chu}</Nhan>
                        <Link to={`/projects/${r.deal_id}`} className="min-w-0 truncate font-semibold text-navy-900 hover:text-accent-700 hover:underline"><span className="so text-slate-500">#{r.so}</span> {r.tieu_de}</Link></div>
                      <p className="mt-0.5 truncate text-xs text-slate-500">{[PHAN[r.phan] || r.phan, r.nguoi || 'Chưa giao', r.viec, r.khach].filter(Boolean).join(' · ')}</p>
                    </div>
                    {r.nguoi && <NutNhac id={r.the_id} ten={`#${r.so} ${r.tieu_de}`} />}
                    {!duong.startsWith('/projects/') && <Link to={duong} className="flex h-9 shrink-0 items-center px-1 text-[13px] font-medium text-accent-700 hover:underline">Mở thẻ</Link>}
                  </li>);
              })}
            </ul>
            {ds.length > 3 && <button type="button" onClick={() => setHet(!het)}
              className={clsx('cham-rong relative mt-2 text-[13px] font-medium text-accent-700 hover:underline', ds.length <= GON && 'md:hidden')}>
              {het ? 'Thu gọn' : `Xem cả ${ds.length} việc`}</button>}
          </>}
    </section>
  );
}
