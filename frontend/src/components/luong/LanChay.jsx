import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { History, Loader2, RotateCw, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { KET_QUA_CHAY, tenLoaiNut } from './mau';

/** Một dòng nhật ký chạy: kết quả, bước nào, chi tiết, lúc nào (+ việc nào nếu xem theo cả quy trình). */
export function DongChay({ r, chonNut, viec }) {
  const [nhan, mau] = KET_QUA_CHAY[r.ket_qua] || [r.ket_qua, 'bg-slate-100 text-slate-600'];
  return (
    <li className="rounded-lg border border-slate-100 px-3 py-2 text-[12.5px]">
      <div className="flex flex-wrap items-center gap-1.5">
        <span className={clsx('rounded px-1.5 py-0.5 text-[11px] font-semibold', mau)}>{nhan}</span>
        {chonNut ? <button onClick={() => chonNut(r.nut_id)} className="font-semibold text-navy-900 hover:text-accent-700 hover:underline">{tenLoaiNut(r.loai_nut)}</button>
          : <b className="font-semibold text-navy-900">{tenLoaiNut(r.loai_nut)}</b>}
        <span className="ml-auto text-[11px] text-slate-400">{gioNgayVN(r.luc)}{r.phien_ban && ` · v${r.phien_ban}`}</span>
      </div>
      {r.chi_tiet && <p className="mt-1 text-slate-600">{r.chi_tiet}</p>}
      {viec}
    </li>
  );
}

/** Bảng bên phải canvas: các lần chạy gần đây của mọi phiên bản quy trình này. Bấm tên bước → chọn nút đó trên canvas. */
export default function LanChay({ luongId, dong, chonNut }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => {
    setLoi('');
    api.get(`/luong/${luongId}/lan-chay`).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [luongId]);
  useEffect(() => { tai(); }, [tai]);
  return (
    <aside className="absolute bottom-3 right-3 top-3 z-10 flex w-[360px] max-w-[calc(100%-1.5rem)] flex-col overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-[0_12px_32px_-8px_rgba(15,23,42,.25)]">
      <div className="flex items-center gap-2.5 border-b border-slate-100 px-4 py-3">
        <span className="flex size-8 items-center justify-center rounded-lg bg-slate-700 text-white"><History className="size-4" aria-hidden /></span>
        <div className="min-w-0 flex-1"><div className="font-semibold">Lần chạy gần đây</div>
          <div className="text-[11px] uppercase tracking-wide text-slate-400">150 bước mới nhất</div></div>
        <button onClick={tai} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100" aria-label="Tải lại"><RotateCw className="size-4" /></button>
        <button onClick={dong} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100" aria-label="Đóng lần chạy"><X className="size-4" /></button>
      </div>
      <div className="flex-1 overflow-y-auto p-3">
        {loi && <p className="rounded-lg bg-rose-50 p-3 text-[12.5px] text-rose-700">{loi}</p>}
        {!ds && !loi && <Loader2 className="mx-auto mt-8 size-5 animate-spin text-slate-400" aria-hidden />}
        {ds && !ds.length && <p className="p-6 text-center text-[13px] text-slate-500">Chưa có lần chạy nào. Khi một việc vào giai đoạn có đường nối, các bước sẽ hiện ở đây.</p>}
        <ul className="space-y-1.5">
          {ds?.map((r) => (
            <DongChay key={r.id} r={r} chonNut={chonNut} viec={r.ban_ghi && (
              <Link to={`/modules/${r.ban_ghi.module_ma}?record=${r.ban_ghi.id}`} className="mt-1 block truncate text-[12px] font-medium text-accent-700 hover:underline">
                {r.ban_ghi.module} #{r.ban_ghi.so} · {r.ban_ghi.tieu_de}</Link>)} />))}
        </ul>
      </div>
    </aside>
  );
}
