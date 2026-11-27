/**
 * Xem file Excel ngay trong trang để so sánh với bảng báo giá (đặt kế bên): vẽ sheet thành bảng có cột A B C, số dòng, ô gộp,
 * số đã định dạng như trong Excel (cell.w). Không dùng HTML của thư viện — tự dựng bảng React nên chữ trong file không chạy được.
 *   <BangSheet ws={...} />            — sheet đã đọc sẵn (hộp nhập Excel)
 *   <XemExcelThe theId={...} />       — tự tìm file Excel đã lưu của thẻ (tab Tài liệu / tệp của việc), tải về rồi vẽ
 */
import { useEffect, useMemo, useState } from 'react';
import { FileSpreadsheet } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayCuaLuc } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';
import { kyLink } from './KhoiTep';
import { TOI_DA_DONG, luoiSheet, tenCot } from '../../../lib/luoiSheet';

let XL = null;
const napXlsx = async () => { if (!XL) XL = await import('xlsx'); return XL; };
export function BangSheet({ ws }) {
  const { dong, cot, bot, rong } = useMemo(() => luoiSheet(ws), [ws]);
  if (!dong.length) return <p className="py-6 text-center text-[13px] text-slate-500">Sheet trống.</p>;
  const rongCot = (c) => Math.min(320, Math.max(48, Math.round((rong[c]?.wch || rong[c]?.width || 10) * 7)));
  return (
    <div className="overflow-auto rounded-lg border border-slate-200 bg-white">
      <table className="border-collapse text-[11.5px] leading-snug text-slate-800" style={{ tableLayout: 'fixed' }}>
        <colgroup><col style={{ width: 36 }} />{cot.map((c) => <col key={c} style={{ width: rongCot(c) }} />)}</colgroup>
        <thead className="sticky top-0 z-10">
          <tr className="bg-slate-100 text-[10.5px] font-semibold text-slate-500">
            <th className="sticky left-0 border border-slate-200 bg-slate-100" />
            {cot.map((c) => <th key={c} className="border border-slate-200 px-1 py-0.5">{tenCot(c)}</th>)}</tr>
        </thead>
        <tbody>
          {dong.map(({ r, o }) => (
            <tr key={r}>
              <th className="sticky left-0 border border-slate-200 bg-slate-100 px-1 text-right text-[10.5px] font-semibold text-slate-500">{r + 1}</th>
              {o.map((x) => (
                <td key={x.c} rowSpan={x.rs} colSpan={x.cs} title={x.chu.length > 40 ? x.chu : undefined}
                  className={`border border-slate-200 px-1.5 py-0.5 align-top ${x.so ? 'so text-right' : ''} ${x.rs > 1 || x.cs > 1 ? 'bg-slate-50/60 font-medium' : ''}`}>
                  <div className="line-clamp-4 whitespace-pre-wrap break-words">{x.chu}</div></td>))}
            </tr>))}
        </tbody>
      </table>
      {bot && <p className="px-2 py-1 text-[11px] text-slate-500">Chỉ hiện {TOI_DA_DONG} dòng đầu.</p>}
    </div>
  );
}

/** Chọn sheet + bảng. */
export function XemSach({ wb, sheet, doiSheet }) {
  return (
    <div className="space-y-2">
      {wb.SheetNames.length > 1 && (
        <div className="flex flex-wrap gap-1" role="tablist" aria-label="Sheet">
          {wb.SheetNames.map((s) => (
            <button key={s} type="button" role="tab" aria-selected={s === sheet} onClick={() => doiSheet(s)}
              className={`rounded-md px-2 py-1 text-[12px] font-medium ${s === sheet ? 'bg-emerald-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'}`}>{s}</button>))}
        </div>)}
      <BangSheet ws={wb.Sheets[sheet]} />
    </div>
  );
}

const laExcel = (t) => /\.xlsx?$/i.test(t.ten || '');

/** File Excel đã lưu của thẻ: mặc định file "Báo giá Excel gốc" mới nhất, đổi được sang file Excel khác của thẻ. */
export function XemExcelThe({ theId }) {
  const [ds, setDs] = useState(null);
  const [chon, setChon] = useState('');
  const [wb, setWb] = useState(null);
  const [sheet, setSheet] = useState('');
  const [loi, setLoi] = useState('');
  useEffect(() => {
    api.get(`/ban-ghi/${theId}/tep`).then(({ data }) => {
      const x = data.filter(laExcel).sort((a, b) => String(b.tao_luc).localeCompare(String(a.tao_luc)));
      setDs(x);
      setChon((x.find((t) => /báo giá excel gốc/i.test(t.ghi_chu || '')) || x[0])?.duong || '');
    }).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [theId]);
  useEffect(() => {
    if (!chon) return;
    let bo = false;
    setWb(null); setLoi('');
    (async () => {
      try {
        const X = await napXlsx();
        const url = (await kyLink([{ duong: chon }]))[chon];
        if (!url) throw new Error('Không lấy được link tệp');
        const r = await fetch(url);
        if (!r.ok) throw new Error('Không tải được tệp');
        const s = X.read(await r.arrayBuffer(), { type: 'array', cellDates: true });
        if (!bo) { setWb(s); setSheet(s.SheetNames[0]); }
      } catch (e) { if (!bo) setLoi(`Không mở được file Excel: ${e.message}`); }
    })();
    return () => { bo = true; };
  }, [chon]);

  if (ds === null) return <div className="h-40 animate-pulse rounded-lg bg-slate-100" />;
  if (!ds.length) return <p className="rounded-lg bg-slate-50 p-4 text-center text-[13px] text-slate-500">Thẻ chưa có file Excel nào (nhập báo giá từ Excel sẽ lưu file gốc vào đây).</p>;
  return (
    <div className="space-y-2">
      <label className="flex items-center gap-2 text-[12.5px]">
        <FileSpreadsheet className="size-4 shrink-0 text-emerald-600" aria-hidden />
        <select value={chon} onChange={(e) => setChon(e.target.value)} className="o-nhap !h-8 min-w-0 flex-1 text-[12.5px]" aria-label="File Excel">
          {ds.map((t) => <option key={t.duong} value={t.duong}>{t.ten}{t.tao_luc ? ` — ${ngayCuaLuc(t.tao_luc)}` : ''}</option>)}</select></label>
      <BaoLoi>{loi}</BaoLoi>
      {wb ? <XemSach wb={wb} sheet={sheet} doiSheet={setSheet} /> : !loi && <div className="h-40 animate-pulse rounded-lg bg-slate-100" />}
    </div>
  );
}
