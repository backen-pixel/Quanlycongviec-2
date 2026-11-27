/**
 * Lịch hẹn & lắp đặt (256, như QLCV1 /crm/events/schedule "Lịch lắp đặt" + danh sách sự kiện): mọi lịch hẹn (thẻ module Sự kiện tạo từ deal)
 * của công ty trong khoảng ngày — bảng theo ngày: giờ, loại, lịch hẹn, deal gốc, khách / SĐT, địa điểm, sale, người phụ trách, trạng thái.
 * Kỳ: 45 ngày tới (mặc định), tuần này, tháng này, tháng sau, tuỳ chọn. Bộ lọc thu trong HopLoc. Xuất CSV. Tạo lịch hẹn: chọn deal → mở thẻ
 * với form lịch hẹn (?hen=1, như kéo thẻ vào giai đoạn "Tự mở tạo lịch hẹn"). Khách / SĐT chỉ có khi người xem thấy deal gốc (SQL quyết).
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarCheck, CalendarDays, CalendarPlus, Download, Hammer, MapPin, Phone, RefreshCw, Search, Sun } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { ymd } from '../lib/lich';
import { taiCsv } from '../lib/csv';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import { HopChonThe } from './QuanLyPhatSinh';

const THU = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
const cong = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
function khoang(k) {
  const nay = new Date(); nay.setHours(0, 0, 0, 0);
  if (k === 'tuan') { const t2 = cong(nay, -((nay.getDay() + 6) % 7)); return [ymd(t2), ymd(cong(t2, 6))]; }
  if (k === 'thang') return [ymd(new Date(nay.getFullYear(), nay.getMonth(), 1)), ymd(new Date(nay.getFullYear(), nay.getMonth() + 1, 0))];
  if (k === 'thang_sau') return [ymd(new Date(nay.getFullYear(), nay.getMonth() + 1, 1)), ymd(new Date(nay.getFullYear(), nay.getMonth() + 2, 0))];
  return [ymd(nay), ymd(cong(nay, 45))];
}
const KY = [['45', '45 ngày tới'], ['tuan', 'Tuần này'], ['thang', 'Tháng này'], ['thang_sau', 'Tháng sau'], ['tuy', 'Tuỳ chọn']];
const MAU_LOAI = { 'Lắp đặt': 'bg-violet-50 text-violet-700', 'Khảo sát': 'bg-sky-50 text-sky-700', 'Bàn giao': 'bg-emerald-50 text-emerald-700',
  'Bảo hành': 'bg-amber-50 text-amber-800', 'Gặp khách': 'bg-rose-50 text-rose-700' };
const MAU_BUOC = { bat_dau: 'xam', thuong: 'lam', thang: 'xanh', huy: 'do' };
const LOC_TRONG = { loai: '', buoc: '', nguoi: '' };
const KHOA_KY = 'lich-hen.ky';

export default function LichHen() {
  const { congTy } = useAuth();
  return congTy ? <Trang key={congTy.id} congTy={congTy} /> : null;
}

function Trang({ congTy }) {
  const [ky, setKy] = useState(() => { try { return localStorage.getItem(KHOA_KY) || '45'; } catch { return '45'; } });
  const [tuy, setTuy] = useState(() => khoang('45'));
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [tao, setTao] = useState(false);
  const di = useNavigate();
  const [tu, den] = ky === 'tuy' ? tuy : khoang(ky);
  const datKy = (k) => { setKy(k); try { localStorage.setItem(KHOA_KY, k); } catch { /* riêng tư */ } };
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));

  const tai = useCallback(() => {
    if (!tu || !den || den < tu) return;
    setDs(null);
    api.get('/theo-doi-module/lich-su-kien', { params: { cong_ty_id: congTy.id, tu, den } })
      .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [congTy.id, tu, den]);
  useEffect(() => { tai(); }, [tai]);

  const tat = ds || [];
  const dsLoai = useMemo(() => [...new Set(tat.map((x) => x.loai).filter(Boolean))], [tat]);
  const dsBuoc = useMemo(() => [...new Set(tat.map((x) => x.buoc).filter(Boolean))], [tat]);
  const dsNguoi = useMemo(() => [...new Map(tat.filter((x) => x.phu_trach_id).map((x) => [x.phu_trach_id, x.phu_trach])).entries()], [tat]);
  const q = tim.trim().toLowerCase();
  const hien = tat.filter((x) => (!loc.loai || x.loai === loc.loai) && (!loc.buoc || x.buoc === loc.buoc) && (!loc.nguoi || x.phu_trach_id === loc.nguoi)
    && (!q || [x.tieu_de, x.dia_diem, x.goc?.tieu_de, x.goc && `#${x.goc.so}`, x.khach?.ten, x.khach?.sdt, x.phu_trach, x.goc?.sale].some((s) => s?.toLowerCase().includes(q))));
  const theoNgay = [...hien.reduce((m, x) => m.set(x.ngay, [...(m.get(x.ngay) || []), x]), new Map()).entries()];
  const chip = [
    loc.loai && { khoa: 'loai', nhan: `Loại: ${loc.loai}`, bo: () => datLoc({ loai: '' }) },
    loc.buoc && { khoa: 'buoc', nhan: loc.buoc, bo: () => datLoc({ buoc: '' }) },
    loc.nguoi && { khoa: 'nguoi', nhan: `Phụ trách: ${dsNguoi.find(([k]) => k === loc.nguoi)?.[1] || '…'}`, bo: () => datLoc({ nguoi: '' }) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map(([v, t]) => <option key={v} value={v}>{t}</option>)}</select></label>);

  const xuat = () => taiCsv(`lich-hen-${tu}-${den}.csv`, [
    ['Ngày', 'Giờ', 'Loại', 'Lịch hẹn', 'Deal', 'Khách', 'SĐT', 'Địa điểm', 'Sale', 'Phụ trách', 'Trạng thái'],
    ...hien.map((x) => [ngayVN(x.ngay), x.gio || '', x.loai || '', x.tieu_de, x.goc ? `#${x.goc.so} ${x.goc.tieu_de}` : '', x.khach?.ten || '', x.khach?.sdt || '',
      x.dia_diem || x.khach?.dia_chi || '', x.goc?.sale || '', x.phu_trach || '', x.buoc || ''])]);

  const nay = homNay();
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Lịch hẹn & lắp đặt']} tieuDe="Lịch hẹn & lắp đặt"
        phu={<span className="so text-[13px] text-slate-500">{ngayVN(tu)} – {ngayVN(den)} · {hien.length} lịch hẹn</span>}>
        <button onClick={tai} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <button onClick={xuat} disabled={!hien.length} className="nut nut-phu"><Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
        <button onClick={() => setTao(true)} className="nut nut-chinh"><CalendarPlus className="size-4" aria-hidden />Tạo lịch hẹn</button>
      </DauTrang>

      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <TheSo nhan="Lịch hẹn trong kỳ" so={tat.length} icon={CalendarDays} tong="lam" />
        <TheSo nhan="Hôm nay" so={tat.filter((x) => x.ngay === nay).length} icon={Sun} tong="vang" />
        <TheSo nhan="Lắp đặt" so={tat.filter((x) => x.loai === 'Lắp đặt').length} icon={Hammer} tong="tim" />
        <TheSo nhan="Đã hoàn thành" so={tat.filter((x) => x.buoc_loai === 'thang').length} icon={CalendarCheck} tong="xanh" />
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm lịch hẹn, deal, khách, SĐT, địa điểm…" aria-label="Tìm lịch hẹn"
            className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="lich-hen" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
          <div className="space-y-2.5">
            {chon('Loại', 'loai', dsLoai.map((x) => [x, x]))}
            {chon('Trạng thái', 'buoc', dsBuoc.map((x) => [x, x]))}
            {chon('Người phụ trách', 'nguoi', dsNguoi)}
          </div>
        </HopLoc>
        <div className="ml-auto inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kỳ">
          {KY.map(([k, t]) => (
            <button key={k} role="tab" aria-selected={ky === k} onClick={() => datKy(k)}
              className={clsx('shrink-0 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', ky === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
        </div>
        {ky === 'tuy' && (
          <div className="flex w-full flex-wrap items-center justify-end gap-2 text-[13px]">
            <label className="flex items-center gap-1.5">Từ <input type="date" value={tuy[0]} onChange={(e) => setTuy(([, b]) => [e.target.value, b])} className="o-nhap !h-9 !w-auto" /></label>
            <label className="flex items-center gap-1.5">Đến <input type="date" value={tuy[1]} onChange={(e) => setTuy(([a]) => [a, e.target.value])} className="o-nhap !h-9 !w-auto" /></label>
          </div>)}
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : !hien.length ? (
          <p className="the p-10 text-center text-[13px] text-slate-500">
            {tat.length ? 'Không có lịch hẹn khớp bộ lọc.' : 'Chưa có lịch hẹn nào trong kỳ này. Bấm "Tạo lịch hẹn", chọn deal rồi điền ngày, giờ, loại, địa điểm.'}</p>
        ) : (
          <div className="the overflow-x-auto">
            <table className="w-full min-w-[1040px] border-collapse text-[13px]">
              <thead>
                <tr className="bg-slate-50 text-left text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                  <th className="w-16 px-3 py-2.5">Giờ</th><th className="w-24 px-2">Loại</th><th className="px-2">Lịch hẹn</th><th className="px-2">Deal</th>
                  <th className="px-2">Khách</th><th className="px-2">Địa điểm</th><th className="px-2">Sale</th><th className="px-2">Phụ trách</th><th className="px-3">Trạng thái</th></tr>
              </thead>
              {theoNgay.map(([ngay, o]) => {
                const d = new Date(`${ngay}T00:00`);
                return (
                  <tbody key={ngay} className="border-t border-slate-200">
                    <tr className={clsx(ngay === nay ? 'bg-amber-50' : ngay < nay ? 'bg-slate-50/60' : 'bg-accent-50/40')}>
                      <td colSpan={9} className="px-3 py-1.5 text-[12.5px] font-semibold text-slate-800">
                        {THU[d.getDay()]}, {ngayVN(ngay)}{ngay === nay && <span className="ml-2 text-amber-700">Hôm nay</span>}
                        <span className="so ml-2 font-normal text-slate-500">{o.length} lịch hẹn</span></td></tr>
                    {o.map((x) => (
                      <tr key={x.id} className="border-t border-slate-100 align-top hover:bg-slate-50/60">
                        <td className="so px-3 py-2.5 font-semibold text-slate-900">{x.gio || '—'}</td>
                        <td className="px-2 py-2.5">{x.loai ? <span className={clsx('rounded-md px-1.5 py-0.5 text-[11.5px] font-semibold', MAU_LOAI[x.loai] || 'bg-slate-100 text-slate-700')}>{x.loai}</span> : '—'}</td>
                        <td className="px-2 py-2.5"><Link to={`/modules/su_kien?record=${x.id}`} className="font-semibold text-slate-900 hover:text-accent-700 hover:underline">{x.tieu_de}</Link></td>
                        <td className="max-w-[220px] px-2 py-2.5">{x.goc
                          ? <Link to={`/modules/${x.goc.module}?record=${x.goc.id}`} className="line-clamp-2 text-accent-700 hover:underline"><span className="so">#{x.goc.so}</span> {x.goc.tieu_de}</Link> : '—'}</td>
                        <td className="px-2 py-2.5">{x.khach ? <>
                          <span className="block font-medium">{x.khach.ten}</span>
                          {x.khach.sdt && <a href={`tel:${x.khach.sdt}`} className="so inline-flex items-center gap-1 text-[12px] text-slate-600 hover:text-accent-700"><Phone className="size-3" aria-hidden />{x.khach.sdt}</a>}</> : <span className="text-slate-400">—</span>}</td>
                        <td className="max-w-[220px] px-2 py-2.5 text-slate-700">{(x.dia_diem || x.khach?.dia_chi)
                          ? <span className="inline-flex gap-1"><MapPin className="mt-0.5 size-3.5 shrink-0 text-slate-400" aria-hidden /><span className="line-clamp-2">{x.dia_diem || x.khach.dia_chi}</span></span> : '—'}</td>
                        <td className="px-2 py-2.5 text-slate-700">{x.goc?.sale || '—'}</td>
                        <td className="px-2 py-2.5 text-slate-700">{x.phu_trach || <span className="text-slate-400">Chưa giao</span>}</td>
                        <td className="px-3 py-2.5">{x.buoc ? <Nhan mau={MAU_BUOC[x.buoc_loai] || 'xam'}>{x.buoc}</Nhan> : '—'}</td>
                      </tr>))}
                  </tbody>);
              })}
            </table>
          </div>)}
      {ds && ds.length >= 2000 && <p className="mt-3 text-[12px] text-slate-500">Chỉ hiện 2000 lịch hẹn đầu — thu hẹp khoảng ngày.</p>}
      {tao && <HopChonThe ma="crm" congTyId={congTy.id} tieuDe="Tạo lịch hẹn" moTa="Chọn deal cần đặt lịch — bước sau mở thẻ với form lịch hẹn (ngày, giờ, loại, địa điểm, người phụ trách)."
        dong={() => setTao(false)} chon={(b) => di(`/modules/crm?record=${b.id}&hen=1`)} />}
    </div>
  );
}
