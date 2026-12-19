/**
 * Hai kiểu xem gom nhóm của trang Dự án (284, docs/22 P1) — chỉ xem, không kéo thả (chuyển cột vẫn làm ở thẻ của từng phần):
 *   KanbanChang: bảy cột theo hành trình (287): Chờ bàn giao → Chờ xưởng nhận → Đang sản xuất → Chờ giao → Giao, lắp → Chờ thu tiền → Xong; cuộn ngang khi chật.
 *   XemHan: CỘT theo hạn đang chạy (trái → phải) — Quá hạn / Hôm nay / Tuần này / Tuần sau / Sau đó / Chưa có hạn; chỉ dự án đang chạy.
 */
import { useRef, useState } from 'react';
import clsx from 'clsx';
import { homNay } from '../../lib/dinhDang';
import { CHANG7, NHOM_HAN, chang7Cua, dangChay, gomNhom, ngayDauNhom, nhomHan } from '../../lib/duAn';
import { TheDuAn } from './TheDuAn';
import HopDoiHanDuAn from './HopDoiHanDuAn';
import MuiTenCuon from '../MuiTenCuon';

const DAU = 'mb-2 flex items-center gap-2 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500';

export function KanbanChang({ ds }) {
  return (
    <ol className="flex gap-3 overflow-x-auto pb-2">
      {gomNhom(ds, CHANG7, chang7Cua).map(([ma, ten, cac]) => (
        <li key={ma} className="w-60 shrink-0 rounded-xl bg-slate-50 p-2 2xl:w-auto 2xl:flex-1 2xl:shrink" aria-label={`${ten}: ${cac.length} dự án`}>
          <div className={DAU}>{ten}<span className="so rounded-full bg-white px-1.5 text-slate-600">{cac.length}</span></div>
          <div className="space-y-1.5 max-md:max-h-[60vh] max-md:overflow-y-auto">
            {cac.map((p) => <TheDuAn key={p.id} p={p} />)}
            {!cac.length && <p className="px-1 py-2 text-[13px] text-slate-500">Không có dự án</p>}
          </div>
        </li>))}
    </ol>
  );
}

// 16/12 (pkmax-bit): kéo dự án đang ở Sản xuất / Lắp đặt sang cột khác = đổi hạn đang chạy (HopDoiHanDuAn), không thả vào Quá hạn / Chưa có hạn
export function XemHan({ ds, onDoi }) {
  const nay = homNay();
  const [toi, setToi] = useState(null);   // cột đang rê vào
  const [doi, setDoi] = useState(null);   // { p, moi }
  const cuonRef = useRef(null);
  const chay = ds.filter(dangChay).sort((a, b) => (a.han_dang_chay || '').localeCompare(b.han_dang_chay || ''));
  if (!chay.length) return <p className="the p-10 text-center text-[13px] text-slate-500">Không có dự án đang chạy nào khớp bộ lọc.</p>;
  const keoDuoc = (p) => !!onDoi && ['san_xuat', 'ldvc'].includes(p.chang) && (p.the || []).some((x) => x.module_ma === p.chang && !x.ket_thuc_luc);
  // 16/12 (pkmax-bit): xếp theo CỘT thời gian trái → phải như Kanban; cột trống vẫn hiện để thấy tuần rảnh
  return (<>
    <div className="relative"><MuiTenCuon cuonRef={cuonRef} buoc={268} />
    <ol ref={cuonRef} className="flex gap-3 overflow-x-auto pb-2" data-huong-dan="du-an-han-cot">
      {gomNhom(chay, NHOM_HAN, (p) => nhomHan(p.han_dang_chay, nay)).map(([ma, ten, cac]) => {
        const moi = onDoi ? ngayDauNhom(ma, nay) : null;
        return (
        <li key={ma} aria-label={`${ten}: ${cac.length} dự án`}
          className={clsx('w-64 shrink-0 rounded-xl p-2 2xl:w-auto 2xl:flex-1 2xl:shrink', ma === 'qua' ? 'bg-rose-50' : ma === 'hom_nay' ? 'bg-orange-50' : 'bg-slate-50', toi === ma && 'ring-2 ring-accent-600')}
          {...(moi && {
            onDragOver: (e) => { if (e.dataTransfer.types.includes('text/plain')) { e.preventDefault(); setToi(ma); } },
            onDragLeave: (e) => { if (!e.currentTarget.contains(e.relatedTarget)) setToi(null); },
            onDrop: (e) => { e.preventDefault(); setToi(null); const p = chay.find((x) => x.id === e.dataTransfer.getData('text/plain')); if (p && nhomHan(p.han_dang_chay, nay) !== ma) setDoi({ p, moi }); },
          })}>
          <div className={clsx(DAU, ma === 'qua' && '!text-rose-700', ma === 'hom_nay' && '!text-orange-700')}>{ten}<span className="so rounded-full bg-white px-1.5 text-slate-600">{cac.length}</span></div>
          <div className="space-y-1.5 max-md:max-h-[60vh] max-md:overflow-y-auto">
            {cac.map((p) => (keoDuoc(p)
              ? <div key={p.id} draggable onDragStart={(e) => { e.dataTransfer.setData('text/plain', p.id); e.dataTransfer.effectAllowed = 'move'; }}
                onDragEnd={() => setToi(null)} title="Kéo sang cột khác để đổi hạn" className="cursor-grab active:cursor-grabbing"><TheDuAn p={p} />
                {/* cảm ứng: kéo thả không chạy → nút mở cùng hộp đổi hạn (hộp có ô ngày) */}
                <div className="mt-1 hidden pointer-coarse:block">
                  <button type="button" onClick={() => setDoi({ p, moi: p.han_dang_chay || nay })} className="nut nut-phu w-full text-[13px]"
                    aria-label={`Đổi hạn dự án #${p.so}`}>Đổi hạn…</button></div></div>
              : <TheDuAn key={p.id} p={p} />))}
            {!cac.length && <p className="px-1 py-2 text-[13px] text-slate-500">Không có dự án</p>}
          </div>
        </li>);
      })}
    </ol></div>
    {doi && <HopDoiHanDuAn p={doi.p} moi={doi.moi} dong={() => setDoi(null)} xong={(tb) => { setDoi(null); onDoi(tb); }} />}
  </>);
}
