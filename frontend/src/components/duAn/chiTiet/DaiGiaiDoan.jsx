/**
 * Dải giai đoạn của dự án (403): mỗi thẻ của chuỗi (deal → Sản xuất → Lắp đặt) một hàng 5 giai đoạn tóm tắt của module đó — đọc từ trên
 * xuống là pipeline của cả dự án. Nút "Chi tiết" ở mỗi giai đoạn mở các cột thật của pipeline thẻ đang đi (cột đang đứng được đánh dấu)
 * và đường mở thẻ trong module. Nút Nhắc (404) ở hàng Sản xuất / Lắp đặt gửi thông báo cho phụ trách thẻ. Thẻ chỉ xem tóm tắt: biết đang ở giai đoạn nào, không thấy cột. Tên + cách xếp cột: Cài đặt module → 5 giai đoạn.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Check, ChevronDown, Columns3, ExternalLink } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';
import { TieuDeThe } from '../../hoSo/TheHoSo';
import { duongThe, khoiCua, TenThe } from './chung';
import { NutNhac } from '../HopNhac';
import { NutDeNghiHan, NutXepLenh } from '../../module/DeNghiHan';

export default function DaiGiaiDoan({ d }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [mo, setMo] = useState(null);   // `${id}:${giai đoạn}` đang mở chi tiết
  const deal = d.deal.id;
  useEffect(() => {
    let bo = false;
    api.get(`/du-an/${deal}/giai-doan`).then((r) => { if (!bo) setDs(r.data); }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [deal]);
  const khoi = khoiCua(d);
  return (
    <section className="the p-5 sm:p-6">
      <TieuDeThe icon={Columns3} phu="Mỗi phần 5 giai đoạn tóm tắt — bấm Chi tiết để xem các cột thật trong mục">Hành trình theo giai đoạn</TieuDeThe>
      <BaoLoi>{loi}</BaoLoi>
      {!ds && !loi && <div className="h-24 animate-pulse rounded-lg bg-slate-100" />}
      <div className="space-y-4">
        {ds?.map((g) => {
          const k = khoi.find((x) => x.ma === g.module_ma);
          const x = k?.the.find((t) => t.id === g.id);
          if (!x) return null;
          const moI = mo?.startsWith(`${g.id}:`) ? Number(mo.split(':')[1]) : null;
          return (
            <div key={g.id}>
              <div className="mb-1.5 flex flex-wrap items-center gap-x-2 text-[13px]">
                <span className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</span>
                <span className="min-w-0 truncate"><TenThe x={x} /></span>
                <span className="text-xs text-slate-500">{x.cong_ty}</span>
                {x.buoc_loai === 'huy' && <span className="text-xs font-semibold text-rose-600">Đã huỷ · {x.buoc}</span>}
                {/* 404: nhắc phụ trách thẻ Sản xuất / Lắp đặt (Sale của deal nhắc được thẻ công ty khác) */}
                {/* 415: Sale đề nghị chủ thẻ đổi hạn — chủ thẻ duyệt thì hạn đổi */}
                {k.ma !== 'crm' && !g.ket_thuc && <span className="ml-auto flex gap-3" data-huong-dan="de-nghi-doi-han"><NutDeNghiHan id={g.id} ten={`${k.ten} #${x.so}`} cu={x.han_chot} nho />
                  {k.ma === 'san_xuat' && <NutXepLenh id={g.id} ten={`${k.ten} #${x.so}`} nho />}{/* 612: PM đề nghị, xưởng duyệt */}
                  <NutNhac id={g.id} ten={`${k.ten} #${x.so}`} nho /></span>}
              </div>
              <ol className="grid grid-cols-5 gap-1.5" aria-label={`${k.ten}: 5 giai đoạn`}>
                {g.ten.map((ten, i) => {
                  const so = i + 1;
                  const xong = g.gd && (so < g.gd || (g.ket_thuc && so === g.gd));   // thẻ đã kết thúc ở cột huỷ: gd trống, không giai đoạn nào xong
                  const dang = !g.ket_thuc && g.gd === so;
                  return (
                    <li key={so} aria-current={dang ? 'step' : undefined}
                      className={clsx('flex min-w-0 flex-col rounded-lg border px-2 py-1.5', dang ? 'border-accent-600 bg-accent-50' : xong ? 'border-emerald-200 bg-emerald-50/60' : 'border-slate-200 bg-white')}>
                      <span className={clsx('flex items-center gap-1 truncate text-xs font-semibold', xong ? 'text-emerald-800' : dang ? 'text-accent-700' : 'text-slate-500')}>
                        {xong && <Check className="size-3.5 shrink-0" aria-hidden />}<span className="truncate" title={ten}>{so}. {ten}</span></span>
                      {dang && x.buoc && <span className="truncate text-[11px] text-slate-600" title={x.buoc}>{x.buoc}</span>}
                      <button type="button" onClick={() => setMo(moI === so ? null : `${g.id}:${so}`)} aria-expanded={moI === so}
                        className="mt-auto flex items-center gap-0.5 self-start pt-0.5 text-[11px] font-semibold text-slate-500 hover:text-accent-700">
                        Chi tiết<ChevronDown className={clsx('size-3 transition', moI === so && 'rotate-180')} aria-hidden /></button>
                    </li>);
                })}
              </ol>
              {moI && (
                <div className="mt-1.5 rounded-lg border border-slate-200 bg-slate-50 px-3 py-2 text-[13px]">
                  <div className="mb-1 font-semibold">{moI}. {g.ten[moI - 1]} — các cột trong {k.ten}</div>
                  {!g.cot ? <p className="text-slate-500">Bạn chỉ xem được tóm tắt thẻ này — cần quyền ở {x.cong_ty} để xem các cột.</p> : <>
                    <ul className="flex flex-wrap gap-1.5">
                      {g.cot.filter((c) => c.gd === moI).map((c) => (
                        <li key={c.ten} className={clsx('rounded px-2 py-0.5 text-xs ring-1', c.dang ? 'bg-accent-600 text-white ring-accent-600' : 'bg-white text-slate-700 ring-slate-200')}>
                          {c.ten}{c.dang && ' · đang ở đây'}</li>))}
                      {!g.cot.some((c) => c.gd === moI) && <li className="text-slate-500">Pipeline của thẻ này không có cột nào ở giai đoạn này.</li>}
                    </ul>
                    <Link to={duongThe(x)} className="mt-2 inline-flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline">
                      <ExternalLink className="size-3.5" aria-hidden />Mở thẻ trong {k.ten}</Link></>}
                </div>)}
            </div>);
        })}
      </div>
    </section>
  );
}
