/**
 * Kế toán — Phải thu theo tuổi nợ (bản vẽ KT2; hàm ke_toan_phai_thu 561). Tuổi nợ theo đợt thanh toán (thu trừ dần theo hạn).
 * Theo deal: mỗi dòng một deal. Theo khách: cộng các deal cùng khách. Ô 0 hiện "—" (không coi trống là 0 khi đọc).
 */
import { useMemo, useState } from 'react';
import clsx from 'clsx';
import { AlarmClockOff, Hourglass, Search, Users, Wallet } from 'lucide-react';
import { tien, tienGon } from '../../lib/module';
import { TheSo } from '../HuyHieu';
import HopLoc from '../HopLoc';
import { NutCsv, xuatCsv } from '../module/baoCao/BangNhom';
import { LinkDeal, soQuaHan } from './TabViec';

const COT = [['tong_hoa_don', 'Tổng hoá đơn'], ['da_thu', 'Đã thu'], ['con_no', 'Còn nợ'], ['chua_toi_han', 'Chưa tới hạn'],
  ['d1_30', '1–30 ngày'], ['d31_60', '31–60 ngày'], ['d61_90', '61–90 ngày'], ['tren_90', 'Trên 90 ngày'], ['chua_co_han', 'Chưa có hạn']];
const TH = 'whitespace-nowrap px-3 py-2.5 text-right text-[12px] font-semibold text-slate-500';
const o = (v, k) => (Number(v) ? <span className={clsx(k === 'tren_90' && 'text-rose-600', k === 'con_no' && 'font-semibold', k === 'con_no' && v < 0 && 'text-violet-700')}
  title={k === 'con_no' && v < 0 ? 'Khách trả dư — cần hoàn hoặc trừ vào hoá đơn sau' : undefined}>{tien(v)}{k === 'con_no' && v < 0 && ' (trả dư)'}</span> : <span className="text-slate-300">—</span>);
const cong = (ds) => Object.fromEntries(COT.map(([k]) => [k, ds.reduce((a, x) => a + Number(x[k] || 0), 0)]));

export default function TabPhaiThu({ phaiThu }) {
  const [tim, setTim] = useState('');
  const [che, setChe] = useState('deal');
  const [loc, setLoc] = useState({ qua_han: false, phu_trach: '' });
  const dsPt = [...new Set((phaiThu || []).map((x) => x.phu_trach).filter(Boolean))].sort();
  const ds = useMemo(() => {
    const q = tim.trim().toLowerCase();
    return (phaiThu || []).filter((x) => (!q || `${x.so} ${x.tieu_de} ${x.khach || ''}`.toLowerCase().includes(q))
      && (!loc.qua_han || soQuaHan(x) > 0) && (!loc.phu_trach || x.phu_trach === loc.phu_trach));
  }, [phaiThu, tim, loc]);
  const dong = useMemo(() => (che === 'deal' ? ds : Object.values(ds.reduce((m, x) => {
    const k = x.khach_id || `deal-${x.id}`;
    (m[k] ||= { khoa: k, khach: x.khach, deal: [] }).deal.push(x);
    return m;
  }, {})).map((g) => ({ ...g, ...cong(g.deal) })).sort((a, b) => b.con_no - a.con_no)), [ds, che]);
  const tong = cong(ds);
  const chip = [loc.qua_han && { khoa: 'qh', nhan: 'Có nợ quá hạn', bo: () => setLoc({ ...loc, qua_han: false }) },
    loc.phu_trach && { khoa: 'pt', nhan: loc.phu_trach, bo: () => setLoc({ ...loc, phu_trach: '' }) }].filter(Boolean);
  if (!phaiThu) return <div className="h-48 animate-pulse rounded-xl bg-slate-100" />;
  return (<>
    <div className="mb-6 grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
      {/* số gọn (tr / tỷ) để ô không tràn; số đủ ở dòng Tổng cộng của bảng */}
      <TheSo nhan="Còn nợ" so={tienGon(tong.con_no)} icon={Wallet} tong="vang" />
      <TheSo nhan="Đã quá hạn" so={tienGon(tong.d1_30 + tong.d31_60 + tong.d61_90 + tong.tren_90)} icon={AlarmClockOff} tong="do" />
      <TheSo nhan="Quá hạn trên 90 ngày" so={tienGon(tong.tren_90)} icon={Hourglass} tong="tim" />
      <TheSo nhan="Deal còn nợ" so={ds.filter((x) => x.con_no > 0).length} icon={Users} tong="lam" />
    </div>
    <div className="mb-4 flex flex-wrap items-start gap-3">
      <label className="relative min-w-[220px] flex-1 sm:max-w-md"><span className="sr-only">Tìm khách, deal</span>
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm khách, deal…" className="o-nhap pl-9" /></label>
      <HopLoc khoa="ke-toan-phai-thu" chip={chip} onXoa={() => setLoc({ qua_han: false, phu_trach: '' })}>
        <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={loc.qua_han} onChange={(e) => setLoc({ ...loc, qua_han: e.target.checked })} />Chỉ deal có nợ quá hạn</label>
        <label className="block"><span className="nhan-truong">Phụ trách</span>
          <select value={loc.phu_trach} onChange={(e) => setLoc({ ...loc, phu_trach: e.target.value })} className="o-nhap !h-9">
            <option value="">Tất cả</option>{dsPt.map((p) => <option key={p}>{p}</option>)}</select></label>
      </HopLoc>
      <NutCsv disabled={!dong.length} onClick={() => xuatCsv({ tenFile: `phai-thu-${che === 'deal' ? 'theo-deal' : 'theo-khach'}-${new Date().toISOString().slice(0, 10)}.csv`,
        nhanDau: che === 'deal' ? 'Deal' : 'Khách', ds: dong, tong, cot: [[(x) => (che === 'deal' ? x.khach || '' : (x.deal || []).map((d) => `#${d.so}`).join(' ')), che === 'deal' ? 'Khách' : 'Deal'], ...COT],
        ten: (x) => (che === 'deal' ? `#${x.so} ${x.tieu_de}` : x.khach || '(chưa có khách)') })} />
      <div className="ml-auto inline-flex rounded-lg bg-slate-100 p-1 text-[13px] font-semibold" role="group" aria-label="Cách xem">
        {[['khach', 'Theo khách'], ['deal', 'Theo deal']].map(([k, t]) => (
          <button key={k} onClick={() => setChe(k)} aria-pressed={che === k} className={clsx('rounded-md px-3 py-1.5', che === k ? 'bg-white text-navy-900 shadow-sm' : 'text-slate-500')}>{t}</button>))}
      </div>
    </div>
    <div className="the min-w-0 overflow-x-auto">
      <table className="bang-dinh w-full min-w-[1100px] text-[13px]">
        <thead className="bg-slate-50"><tr><th className={`${TH} !text-left`}>{che === 'deal' ? 'Deal' : 'Khách'}</th>
          <th className={`${TH} !text-left`}>{che === 'deal' ? 'Khách' : 'Deal'}</th>
          {COT.map(([k, t]) => <th key={k} className={clsx(TH, k === 'tren_90' && '!text-rose-600')}>{t}</th>)}</tr></thead>
        <tbody className="divide-y divide-slate-100">
          {dong.map((x) => (
            <tr key={x.id || x.khoa} className="align-top">
              {che === 'deal' ? <><td className="min-w-[220px] px-3 py-2.5"><LinkDeal x={x} />{x.phu_trach && <span className="block text-[12px] text-slate-500">{x.phu_trach}</span>}</td>
                <td className="min-w-[160px] px-3 py-2.5">{x.khach || '—'}</td></>
                : <><td className="px-3 py-2.5 font-medium">{x.khach || '(chưa có khách)'}</td>
                  <td className="px-3 py-2.5">{x.deal.map((d) => <div key={d.id}><LinkDeal x={d} /></div>)}</td></>}
              {COT.map(([k]) => <td key={k} className="so whitespace-nowrap px-3 py-2.5 text-right">{o(x[k], k)}</td>)}
            </tr>))}
          {!dong.length && <tr><td colSpan={COT.length + 2} className="px-4 py-10 text-center text-slate-500">Không còn khoản phải thu. Hoá đơn còn nợ sẽ hiện ở đây.</td></tr>}
        </tbody>
        {dong.length > 0 && <tfoot className="bg-slate-50 font-semibold"><tr><td className="px-3 py-2.5" colSpan={2}>Tổng cộng</td>
          {COT.map(([k]) => <td key={k} className="so whitespace-nowrap px-3 py-2.5 text-right">{o(tong[k], k)}</td>)}</tr></tfoot>}
      </table>
    </div>
    {ds.some((x) => x.con_no < 0) && <p className="mt-2 text-[12px] text-slate-500">
      {ds.filter((x) => x.con_no < 0).length} deal khách trả dư, tổng {tien(-ds.filter((x) => x.con_no < 0).reduce((a, x) => a + Number(x.con_no), 0))}: đã trừ vào Còn nợ, không chia tuổi nợ (cần hoàn tiền hoặc trừ vào hoá đơn sau).</p>}
  </>);
}
