/**
 * "Ai đang làm gì cho đơn này" (bản vẽ Stitch design/stitch-erp/chi-tiet-du-an-dieu-khien-theo-phan.png, 16/12) — thay "Chuỗi thẻ" ở cột trái.
 * Trải ngang theo bước: Thiết kế → Sản xuất → Lắp đặt (khoiCua: mỗi phần một cột, cột cao theo nội dung). Mỗi thẻ là một câu dễ đọc:
 * ai (người giữ / công ty) đang ở cột nào, bước mấy, hạn; chưa nhận lệnh thì nền đỏ nhạt + nút "Nhắc nhận lệnh". Nút có chữ: Nhắc · Mở để xử lý
 * (mở ngăn thẻ tại trang). Thẻ chỉ xem tóm tắt: không có Mở. Thẻ đã xong gom một dòng "Đã xong N phần việc · Xem lại" khi phần đó còn việc mở.
 * Chỉ dùng dữ liệu chi_tiet_du_an đã có (tom_tat_the) — không quyền mới.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { ArrowRight, CheckCircle2, Eye, SlidersHorizontal } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { tinhTrang } from '../../../lib/dieuKhienDuAn';
import { NutNhac } from '../HopNhac';
import { khoiCua } from './chung';

const CO_TIEP_NHAN = ['san_xuat', 'ldvc'];
const TEN_PHAN = { crm: 'Thiết kế', san_xuat: 'Sản xuất', ldvc: 'Lắp đặt' };
const TT = { xong: ['Đã xong', 'text-emerald-700'], dang: ['Đang làm', 'text-accent-700'], chua: ['Chưa tới', 'text-slate-500'] };
const chuCai = (s) => (s || '?').split(/\s+/).filter(Boolean).slice(-2).map((w) => w[0]).join('').toUpperCase();
const conNgay = (han, hom) => Math.round((new Date(han) - new Date(hom)) / 864e5);

function Viec({ x, k, giu, moThe, hom, ctBan }) {
  const xong = !!x.ket_thuc_luc;
  const chuaNhan = CO_TIEP_NHAN.includes(k.ma) && !xong && !x.tiep_nhan_luc;   // chỉ lệnh Sản xuất / Lắp đặt có bước tiếp nhận (260, 262)
  const i = x.buoc_ds ? x.buoc_ds.findIndex((g) => g.dang) : -1;
  const n = !xong && x.han_chot ? conNgay(x.han_chot, hom) : null;
  const ten = `#${x.so} ${x.tieu_de}`;
  const cau = chuaNhan ? <><b className="font-semibold">{x.cong_ty}</b> chưa nhận lệnh</>
    : xong ? <><b className="font-semibold">{x.phu_trach || x.cong_ty}</b> {k.ma === 'crm' ? (x.buoc_loai === 'thang' ? 'đã chốt đơn' : 'đã đóng deal') : 'đã làm xong'}</>
      : <><b className="font-semibold">{x.phu_trach || 'Chưa có người giữ'}</b>{x.cong_ty && x.cong_ty !== ctBan && ` (${x.cong_ty})`} đang ở <b className="font-semibold">{x.buoc}</b></>;
  return (
    <div className={clsx('rounded-xl border p-3', chuaNhan || x.qua_han ? 'border-rose-200 bg-rose-50/60' : 'border-slate-200 bg-white')}>
      <div className="flex gap-2.5">
        <span className="grid size-8 shrink-0 place-items-center rounded-full bg-slate-100 text-[11px] font-semibold text-slate-600" aria-hidden>
          {chuaNhan ? '?' : chuCai(x.phu_trach || x.cong_ty)}</span>
        <div className="min-w-0 flex-1">
          <p className="text-[13px] leading-snug text-navy-900">{cau}</p>
          <p className="truncate text-xs text-slate-500" title={ten}>{x.tieu_de} · {x.module} #{x.so}</p>
          {!xong && (i >= 0 || x.han_chot) && (
            <p className="mt-0.5 text-xs text-slate-600">{[i >= 0 && `Bước ${i + 1}/${x.buoc_ds.length}`, x.han_chot && `hạn ${ngayVN(x.han_chot).slice(0, 5)}`,
              n != null && (n < 0 ? null : n === 0 ? 'hôm nay' : `còn ${n} ngày`)].filter(Boolean).join(' · ')}</p>)}
          <p className="mt-1 flex flex-wrap gap-1">
            {giu?.id === x.id && <span className="rounded-full bg-accent-50 px-2 py-0.5 text-[11px] font-semibold text-accent-700">Người giữ đơn</span>}
            {chuaNhan && <span className="rounded-full bg-amber-50 px-2 py-0.5 text-[11px] font-semibold text-amber-700">Chờ tiếp nhận</span>}
            {n != null && n < 0 && <span className="rounded-full bg-rose-100 px-2 py-0.5 text-[11px] font-semibold text-rose-700">Trễ {-n} ngày</span>}
          </p>
          {!x.mo_duoc && <p className="mt-1 flex items-center gap-1 text-xs text-slate-500"><Eye className="size-3.5" aria-hidden />Bạn chỉ xem được tóm tắt phần này</p>}
        </div>
      </div>
      <div className="mt-2 flex flex-wrap justify-end gap-1.5">
        {k.ma !== 'crm' && !xong && <NutNhac nhoGon id={x.id} ten={ten} chu={chuaNhan ? 'Nhắc nhận lệnh' : undefined} />}
        {x.mo_duoc && <button type="button" onClick={() => moThe(x)} className="nut nut-phu !h-8 shrink-0 !px-2.5 text-xs"><SlidersHorizontal className="size-3.5" aria-hidden />Mở để xử lý</button>}
      </div>
    </div>
  );
}

function Cot({ k, so, giu, moThe, hom, ctBan }) {
  const [hienXong, setHienXong] = useState(false);
  const mo = k.the.filter((x) => !x.ket_thuc_luc);
  const tt = !k.the.length ? 'chua' : mo.length ? 'dang' : 'xong';
  const an = mo.length && !hienXong ? k.the.length - mo.length : 0;   // còn việc mở thì gom thẻ đã xong
  const ds = an ? mo : k.the;
  return (
    <section aria-label={`Bước ${so}: ${TEN_PHAN[k.ma] || k.ten}`}
      className={clsx('min-w-0 rounded-xl border bg-slate-50/70 p-3', tt === 'dang' ? 'border-slate-200 border-t-[3px] border-t-accent-600' : 'border-slate-200')}>
      <div className="mb-2.5 flex items-center gap-2">
        <span className={clsx('grid size-6 place-items-center rounded-full text-xs font-semibold',
          tt === 'xong' ? 'bg-emerald-600 text-white' : tt === 'dang' ? 'bg-accent-600 text-white' : 'bg-slate-200 text-slate-600')}>{so}</span>
        <h3 className="flex-1 text-[14px] font-semibold text-navy-900">{TEN_PHAN[k.ma] || k.ten}</h3>
        <span className={clsx('flex items-center gap-1 text-xs font-semibold', TT[tt][1])}>{tt === 'xong' && <CheckCircle2 className="size-3.5" aria-hidden />}{TT[tt][0]}</span>
      </div>
      <div className="space-y-2">
        {ds.map((x) => <Viec key={x.id} x={x} k={k} giu={giu} moThe={moThe} hom={hom} ctBan={ctBan} />)}
        {!k.the.length && <p className="px-1 py-3 text-[13px] text-slate-500">Chưa có phần việc.</p>}
        {an > 0 && <button type="button" onClick={() => setHienXong(true)} className="px-1 text-xs font-semibold text-accent-700 hover:underline">Đã xong {an} phần việc · Xem lại</button>}
      </div>
    </section>
  );
}

export default function AiDangLam({ d, moThe, mo }) {
  const hom = homNay();
  const { giu } = tinhTrang(d, hom);
  const cot = khoiCua(d).filter((k) => k.the.length || TEN_PHAN[k.ma]);
  const tat = [d.deal, ...d.the];
  return (
    <section className="the mb-4 p-4 sm:p-5" aria-label="Ai đang làm gì cho đơn này" data-huong-dan="ai-dang-lam">
      <div className="mb-3 flex flex-wrap items-baseline gap-x-3 gap-y-1">
        <h2 className="text-[17px] font-semibold text-navy-900">Ai đang làm gì cho đơn này</h2>
        <span className="text-xs text-slate-500">{new Set(tat.map((x) => x.cong_ty).filter(Boolean)).size} bên · {tat.length} phần việc</span>
        <button type="button" onClick={() => mo('tien_do')} className="ml-auto text-xs font-semibold text-accent-700 hover:underline">Xem dòng thời gian đầy đủ</button>
      </div>
      <div className="grid items-start gap-3 lg:grid-cols-[repeat(var(--so-cot),minmax(0,1fr))]" style={{ '--so-cot': cot.length }}>
        {cot.map((k, i) => (
          <div key={k.ma} className="relative min-w-0">
            <Cot k={k} so={i + 1} giu={giu} moThe={moThe} hom={hom} ctBan={d.deal.cong_ty} />
            {i < cot.length - 1 && <ArrowRight className="absolute -right-3 top-4 z-10 hidden size-3.5 text-slate-400 lg:block" aria-hidden />}
          </div>))}
      </div>
    </section>
  );
}
