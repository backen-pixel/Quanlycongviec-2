/**
 * Kế toán — Lãi gộp dự án (bản vẽ KT6; hàm ke_toan_lai_gop 561 = tien_du_an từng deal). Nguồn chưa có dữ liệu hiện "—", không coi là 0;
 * còn thiếu nguồn thì lãi gộp là "tạm tính" (chữ xám, nhãn vàng ghi thiếu gì). Giá đặt xưởng chưa có cột (chờ Sản xuất v0.3) nên hay thiếu.
 */
import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { Search } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { TEN_NGUON } from '../../lib/duAnChiTiet';
import { tien } from '../../lib/module';
import { BaoLoi, Nhan } from '../HuyHieu';
import HopLoc from '../HopLoc';
import { NutCsv, xuatCsv } from '../module/baoCao/BangNhom';
import { LinkDeal } from './TabViec';

const NGUON = ['dat_xuong', 'mua_hang', 'phi_vc_ld', 'phat_sinh'];
const TH = 'whitespace-nowrap px-3 py-2.5 text-right text-[12px] font-semibold text-slate-500';

function OChiPhi({ c }) {
  if (!c || c.bi_an) return <span className="text-slate-300" title={c?.bi_an ? 'Có dòng bạn không được xem' : undefined}>—</span>;
  return c.so_dong > 0 ? tien(c.so_tien) : <span className="text-slate-300">—</span>;
}

export default function TabLaiGop({ congTyId }) {
  const [dl, setDl] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [tt, setTt] = useState('');   // '' | 'du' | 'tam'
  useEffect(() => {
    setDl(null); setLoi('');
    api.get('/chung-tu/lai-gop', { params: { cong_ty_id: congTyId } }).then((r) => setDl(r.data)).catch((e) => { setDl({ ds: [] }); setLoi(loiCua(e)); });
  }, [congTyId]);
  const ds = useMemo(() => {
    const q = tim.trim().toLowerCase();
    return (dl?.ds || []).filter((x) => (!q || `${x.so} ${x.tieu_de} ${x.khach || ''} ${x.phu_trach || ''}`.toLowerCase().includes(q))
      && (!tt || (tt === 'du') === !x.thieu_nguon?.length));
  }, [dl, tim, tt]);
  if (!dl) return <div className="h-48 animate-pulse rounded-xl bg-slate-100" />;
  return (<>
    <BaoLoi>{loi}</BaoLoi>
    <div className="mb-4 flex flex-wrap items-start gap-3">
      <label className="relative min-w-[220px] flex-1 sm:max-w-md"><span className="sr-only">Tìm dự án, sale</span>
        <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
        <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm dự án, khách, sale…" className="o-nhap pl-9" /></label>
      <HopLoc khoa="ke-toan-lai-gop" onXoa={() => setTt('')}
        chip={tt ? [{ khoa: 'tt', nhan: tt === 'du' ? 'Đủ nguồn' : 'Tạm tính', bo: () => setTt('') }] : []}>
        <label className="block"><span className="nhan-truong">Trạng thái</span>
          <select value={tt} onChange={(e) => setTt(e.target.value)} className="o-nhap !h-9">
            <option value="">Tất cả</option><option value="du">Đủ nguồn</option><option value="tam">Tạm tính (còn thiếu nguồn)</option></select></label>
      </HopLoc>
      <div className="ml-auto"><NutCsv disabled={!ds.length} onClick={() => xuatCsv({ tenFile: `lai-gop-du-an-${new Date().toISOString().slice(0, 10)}.csv`, nhanDau: 'Dự án', ds,
        ten: (x) => `#${x.so} ${x.tieu_de}`, cot: [[(x) => x.khach || '', 'Khách'], [(x) => x.phu_trach || '', 'Sale'], ['doanh_thu_truoc_thue', 'Doanh thu trước thuế'],
          ...NGUON.map((n) => [(x) => { const c = x.chi_phi?.find((y) => y.nguon === n); return c && !c.bi_an && c.so_dong > 0 ? c.so_tien : ''; }, TEN_NGUON[n]]),
          ['lai_gop', 'Lãi gộp'], [(x) => (x.thieu_nguon?.length ? `Tạm tính, thiếu: ${x.thieu_nguon.map((n) => TEN_NGUON[n] || n).join(', ')}` : 'Đủ nguồn'), 'Trạng thái']] })} /></div>
    </div>
    {dl.cat && <p className="mb-3 text-[12px] text-amber-700">Chỉ hiện 300 / {dl.tong} dự án có hoá đơn mới nhất.</p>}
    <div className="the min-w-0 overflow-x-auto">
      <table className="bang-dinh w-full min-w-[1100px] text-[13px]">
        <thead className="bg-slate-50"><tr><th className={`${TH} !text-left`}>Dự án</th><th className={`${TH} !text-left`}>Sale</th>
          <th className={TH}>Doanh thu trước thuế</th>{NGUON.map((n) => <th key={n} className={TH}>{TEN_NGUON[n]}</th>)}
          <th className={TH}>Lãi gộp</th><th className={TH}>Tỷ lệ</th><th className={`${TH} !text-left`}>Trạng thái</th></tr></thead>
        <tbody className="divide-y divide-slate-100">
          {ds.map((x) => {
            const tam = x.thieu_nguon?.length > 0;
            const lai = x.lai_gop == null ? null : Number(x.lai_gop);
            const tyLe = !tam && lai != null && Number(x.doanh_thu_truoc_thue) ? (lai / Number(x.doanh_thu_truoc_thue)) * 100 : null;
            return (
              <tr key={x.id} className="align-top">
                <td className="min-w-[220px] px-3 py-2.5"><LinkDeal x={x} />{x.khach && <span className="block text-[12px] text-slate-500">{x.khach}</span>}</td>
                <td className="px-3 py-2.5 text-slate-600">{x.phu_trach || '—'}</td>
                <td className="so whitespace-nowrap px-3 py-2.5 text-right">{tien(x.doanh_thu_truoc_thue)}</td>
                {NGUON.map((n) => <td key={n} className="so whitespace-nowrap px-3 py-2.5 text-right"><OChiPhi c={x.chi_phi?.find((c) => c.nguon === n)} /></td>)}
                <td title={tam ? 'Chỉ trừ các nguồn chi phí đã có số, chưa phải lãi thật' : undefined} className={clsx('so whitespace-nowrap px-3 py-2.5 text-right font-semibold', tam ? 'italic text-slate-400' : lai < 0 ? 'text-rose-600' : '')}>
                  {lai == null ? '—' : tien(lai)}</td>
                <td className={clsx('so px-3 py-2.5 text-right', tam ? 'italic text-slate-400' : tyLe < 0 && 'text-rose-600')}>
                  {tyLe == null ? '—' : `${tyLe.toLocaleString('vi-VN', { maximumFractionDigits: 1 })}%`}</td>
                <td className="whitespace-nowrap px-3 py-2.5">{tam ? (() => {
                  const ten = x.thieu_nguon.map((n) => (TEN_NGUON[n] || n).toLowerCase());
                  return <><Nhan mau="vang">Tạm tính</Nhan>
                    <span className="mt-1 block text-[11.5px] text-slate-500" title={`Thiếu: ${ten.join(', ')}`}>{ten.length > 1 ? `Thiếu ${ten.length} nguồn` : `Thiếu ${ten[0]}`}</span></>;
                })() : <Nhan mau="xanh">Đủ nguồn</Nhan>}</td>
              </tr>);
          })}
          {!ds.length && <tr><td colSpan={NGUON.length + 6} className="px-4 py-10 text-center text-slate-500">Chưa có dự án nào có hoá đơn.</td></tr>}
        </tbody>
      </table>
    </div>
  </>);
}
