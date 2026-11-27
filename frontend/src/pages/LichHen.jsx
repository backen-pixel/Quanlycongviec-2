/**
 * Sự kiện (256, như QLCV1 /crm/events + "Lịch lắp đặt"): mọi sự kiện (thẻ module Sự kiện — khảo sát, lắp đặt, bàn giao, bảo hành,
 * gặp khách) của công ty. Kiểu xem: Lịch tháng (mặc định; bấm ngày xem danh sách ngày đó), Danh sách (bảng theo ngày, như Lịch lắp đặt),
 * Thẻ (feed), Báo cáo tháng (theo người phụ trách × loại). Trên mỗi sự kiện: Hoàn thành / Huỷ (có lý do) — chuyển giai đoạn của thẻ.
 * Tạo sự kiện ngay trên trang: gắn deal (tao_su_kien_tu_the — nối với deal, gợi ý địa điểm = địa chỉ khách) hoặc không gắn (thẻ Sự kiện thường).
 * Khách / SĐT chỉ có khi người xem thấy deal gốc (SQL lich_su_kien quyết). Loại sự kiện = lựa chọn của trường "Loại sự kiện" (sửa ở Cài đặt module).
 * Chưa có: người tham gia xác nhận / từ chối, bình luận ngay trên trang (mở thẻ sự kiện để dùng thành viên + bình luận của thẻ).
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { BarChart3, CalendarCheck, CalendarDays, CalendarPlus, Check, ChevronLeft, ChevronRight, Download, Hammer, LayoutGrid, List,
  Loader2, MapPin, Phone, RefreshCw, Search, Sun, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { ymd } from '../lib/lich';
import { useModules } from '../lib/module';
import { taiCsv } from '../lib/csv';
import { BaoLoi, DauTrang, HopThoai, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import ONgay from '../components/ONgay';
import { useTruong } from '../components/module/KhoiTruong';

const THU = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
const THU_LICH = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const cong = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const thu2 = (d) => cong(d, -((d.getDay() + 6) % 7));
function khoang(k) {
  const nay = new Date(); nay.setHours(0, 0, 0, 0);
  if (k === 'tuan') { const t2 = thu2(nay); return [ymd(t2), ymd(cong(t2, 6))]; }
  if (k === 'thang') return [ymd(new Date(nay.getFullYear(), nay.getMonth(), 1)), ymd(new Date(nay.getFullYear(), nay.getMonth() + 1, 0))];
  if (k === 'thang_sau') return [ymd(new Date(nay.getFullYear(), nay.getMonth() + 1, 1)), ymd(new Date(nay.getFullYear(), nay.getMonth() + 2, 0))];
  return [ymd(nay), ymd(cong(nay, 45))];
}
const KY = [['45', '45 ngày tới'], ['tuan', 'Tuần này'], ['thang', 'Tháng này'], ['thang_sau', 'Tháng sau'], ['tuy', 'Tuỳ chọn']];
const XEM = [['lich', 'Lịch', CalendarDays], ['ds', 'Danh sách', List], ['the', 'Thẻ', LayoutGrid], ['bao_cao', 'Báo cáo tháng', BarChart3]];
const MAU_LOAI = { 'Lắp đặt': 'bg-violet-50 text-violet-700 border-violet-200', 'Khảo sát': 'bg-sky-50 text-sky-700 border-sky-200',
  'Bàn giao': 'bg-emerald-50 text-emerald-700 border-emerald-200', 'Bảo hành': 'bg-amber-50 text-amber-800 border-amber-200',
  'Gặp khách': 'bg-rose-50 text-rose-700 border-rose-200' };
const mauLoai = (l) => MAU_LOAI[l] || 'bg-slate-100 text-slate-700 border-slate-200';
const MAU_BUOC = { bat_dau: 'xam', thuong: 'lam', thang: 'xanh', huy: 'do' };
const LOC_TRONG = { loai: '', buoc: '', nguoi: '' };
const doc = (k, md) => { try { return localStorage.getItem(k) || md; } catch { return md; } };
const ghi = (k, v) => { try { localStorage.setItem(k, v); } catch { /* riêng tư */ } };

export default function LichHen() {
  const { congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  if (!congTy || !dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  return <Trang key={congTy.id} congTy={congTy} module={dsModule.find((m) => m.ma === 'su_kien')} />;
}

function Trang({ congTy, module }) {
  const [xem, setXem] = useState(() => doc('su-kien.xem', 'lich'));
  const [ky, setKy] = useState(() => doc('su-kien.ky', '45'));
  const [tuy, setTuy] = useState(() => khoang('45'));
  const [thang, setThang] = useState(() => { const d = new Date(); return new Date(d.getFullYear(), d.getMonth(), 1); });
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [tao, setTao] = useState(null);       // null | { ngay }
  const [huy, setHuy] = useState(null);       // sự kiện đang hỏi lý do huỷ
  const [dang, setDang] = useState('');
  const [nguoiDs, setNguoiDs] = useState([]);
  const theoThang = xem === 'lich' || xem === 'bao_cao';
  const dauLuoi = thu2(thang); const cuoiThang = new Date(thang.getFullYear(), thang.getMonth() + 1, 0);
  const [tu, den] = theoThang ? (xem === 'lich' ? [ymd(dauLuoi), ymd(cong(thu2(cuoiThang), 6))] : [ymd(thang), ymd(cuoiThang)]) : ky === 'tuy' ? tuy : khoang(ky);
  const datXem = (k) => { setXem(k); ghi('su-kien.xem', k); };
  const datKy = (k) => { setKy(k); ghi('su-kien.ky', k); };
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const buoc = useMemo(() => (module?.buoc || []).filter((b) => b.dang_hoat_dong !== false).sort((a, b) => a.thu_tu - b.thu_tu), [module]);
  const buocXong = buoc.find((b) => b.loai === 'thang'); const buocHuy = buoc.find((b) => b.loai === 'huy');

  const tai = useCallback(() => {
    if (!tu || !den || den < tu) return;
    api.get('/theo-doi-module/lich-su-kien', { params: { cong_ty_id: congTy.id, tu, den } })
      .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  }, [congTy.id, tu, den]);
  useEffect(() => { setDs(null); tai(); }, [tai]);
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);

  const lam = async (x, fn, xong) => { setDang(x.id); setLoi(''); setTb(''); try { await fn(); setTb(xong); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); } };
  const hoanThanh = (x) => lam(x, () => api.post(`/ban-ghi/${x.id}/chuyen-buoc`, { buoc_id: buocXong.id }), `Đã hoàn thành "${x.tieu_de}".`);
  const ht = { dang, hoanThanh: buocXong && hoanThanh, huy: buocHuy && setHuy };

  const tat = ds || [];
  const dsLoai = useMemo(() => [...new Set(tat.map((x) => x.loai).filter(Boolean))], [tat]);
  const dsBuoc = useMemo(() => [...new Set(tat.map((x) => x.buoc).filter(Boolean))], [tat]);
  const dsNguoi = useMemo(() => [...new Map(tat.filter((x) => x.phu_trach_id).map((x) => [x.phu_trach_id, x.phu_trach])).entries()], [tat]);
  const q = tim.trim().toLowerCase();
  const hien = tat.filter((x) => (!loc.loai || x.loai === loc.loai) && (!loc.buoc || x.buoc === loc.buoc) && (!loc.nguoi || x.phu_trach_id === loc.nguoi)
    && (!q || [x.tieu_de, x.dia_diem, x.goc?.tieu_de, x.goc && `#${x.goc.so}`, x.khach?.ten, x.khach?.sdt, x.phu_trach, x.goc?.sale].some((s) => s?.toLowerCase().includes(q))));
  const chip = [
    loc.loai && { khoa: 'loai', nhan: `Loại: ${loc.loai}`, bo: () => datLoc({ loai: '' }) },
    loc.buoc && { khoa: 'buoc', nhan: loc.buoc, bo: () => datLoc({ buoc: '' }) },
    loc.nguoi && { khoa: 'nguoi', nhan: `Phụ trách: ${dsNguoi.find(([k]) => k === loc.nguoi)?.[1] || '…'}`, bo: () => datLoc({ nguoi: '' }) },
  ].filter(Boolean);
  const chon = (nhan, k, opts) => (
    <label className="block"><span className="nhan-truong">{nhan}</span>
      <select value={loc[k]} onChange={(e) => datLoc({ [k]: e.target.value })} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{opts.map(([v, t]) => <option key={v} value={v}>{t}</option>)}</select></label>);
  const xuat = () => taiCsv(`su-kien-${tu}-${den}.csv`, [
    ['Ngày', 'Giờ', 'Loại', 'Sự kiện', 'Deal', 'Khách', 'SĐT', 'Địa điểm', 'Sale', 'Phụ trách', 'Trạng thái'],
    ...hien.map((x) => [ngayVN(x.ngay), x.gio || '', x.loai || '', x.tieu_de, x.goc ? `#${x.goc.so} ${x.goc.tieu_de}` : '', x.khach?.ten || '', x.khach?.sdt || '',
      x.dia_diem || x.khach?.dia_chi || '', x.goc?.sale || '', x.phu_trach || '', x.buoc || ''])]);
  const trongKy = theoThang && xem === 'lich' ? tat.filter((x) => x.ngay >= ymd(thang) && x.ngay <= ymd(cuoiThang)) : tat;
  const nay = homNay();

  if (!module) return <div className="p-8"><BaoLoi>Công ty chưa dùng module Sự kiện — bật module ở Cấu hình công ty.</BaoLoi></div>;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Sự kiện']} tieuDe="Sự kiện"
        phu={<span className="so text-[13px] text-slate-500">{theoThang ? `Tháng ${thang.getMonth() + 1}/${thang.getFullYear()}` : `${ngayVN(tu)} – ${ngayVN(den)}`} · {hien.length} sự kiện</span>}>
        <button onClick={tai} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        <button onClick={xuat} disabled={!hien.length} className="nut nut-phu"><Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
        <button onClick={() => setTao({ ngay: nay })} className="nut nut-chinh"><CalendarPlus className="size-4" aria-hidden />Tạo sự kiện</button>
      </DauTrang>

      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <TheSo nhan={theoThang ? 'Sự kiện trong tháng' : 'Sự kiện trong kỳ'} so={trongKy.length} icon={CalendarDays} tong="lam" />
        <TheSo nhan="Hôm nay" so={tat.filter((x) => x.ngay === nay).length} icon={Sun} tong="vang" />
        <TheSo nhan="Lắp đặt" so={trongKy.filter((x) => x.loai === 'Lắp đặt').length} icon={Hammer} tong="tim" />
        <TheSo nhan="Đã hoàn thành" so={trongKy.filter((x) => x.buoc_loai === 'thang').length} icon={CalendarCheck} tong="xanh" />
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[220px] flex-1 sm:max-w-sm">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm sự kiện, deal, khách, SĐT, địa điểm…" aria-label="Tìm sự kiện"
            className="o-nhap !h-10 pl-9 text-[13px]" /></label>
        <HopLoc khoa="su-kien" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
          <div className="space-y-2.5">
            {chon('Loại', 'loai', dsLoai.map((x) => [x, x]))}
            {chon('Trạng thái', 'buoc', dsBuoc.map((x) => [x, x]))}
            {chon('Người phụ trách', 'nguoi', dsNguoi)}
          </div>
        </HopLoc>
        <div className="ml-auto inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kiểu xem">
          {XEM.map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={xem === k} onClick={() => datXem(k)}
              className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', xem === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>
      </div>
      <div className="mb-3 flex flex-wrap items-center justify-end gap-2 text-[13px]">
        {theoThang ? (
          <div className="flex items-center gap-1">
            <button onClick={() => setThang((t) => new Date(t.getFullYear(), t.getMonth() - 1, 1))} className="nut nut-phu !h-9 !px-2.5" aria-label="Tháng trước"><ChevronLeft className="size-4" /></button>
            <span className="so min-w-28 text-center font-semibold">Tháng {thang.getMonth() + 1}/{thang.getFullYear()}</span>
            <button onClick={() => setThang((t) => new Date(t.getFullYear(), t.getMonth() + 1, 1))} className="nut nut-phu !h-9 !px-2.5" aria-label="Tháng sau"><ChevronRight className="size-4" /></button>
            <button onClick={() => { const d = new Date(); setThang(new Date(d.getFullYear(), d.getMonth(), 1)); }} className="nut nut-phu !h-9">Hôm nay</button>
          </div>
        ) : (<>
          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kỳ">
            {KY.map(([k, t]) => (
              <button key={k} role="tab" aria-selected={ky === k} onClick={() => datKy(k)}
                className={clsx('shrink-0 rounded-lg px-3 py-1 text-[12.5px] font-semibold transition', ky === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
          </div>
          {ky === 'tuy' && <>
            <label className="flex items-center gap-1.5">Từ <input type="date" value={tuy[0]} onChange={(e) => setTuy(([, b]) => [e.target.value, b])} className="o-nhap !h-9 !w-auto" /></label>
            <label className="flex items-center gap-1.5">Đến <input type="date" value={tuy[1]} onChange={(e) => setTuy(([a]) => [a, e.target.value])} className="o-nhap !h-9 !w-auto" /></label></>}
        </>)}
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : xem === 'lich' ? <XemLich ds={hien} thang={thang} dauLuoi={dauLuoi} ht={ht} taoNgay={(ngay) => setTao({ ngay })} />
          : !hien.length ? (
            <p className="the p-10 text-center text-[13px] text-slate-500">
              {tat.length ? 'Không có sự kiện khớp bộ lọc.' : 'Chưa có sự kiện nào trong kỳ này. Bấm "Tạo sự kiện".'}</p>)
            : xem === 'ds' ? <XemDanhSach ds={hien} ht={ht} />
              : xem === 'the' ? <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">{hien.map((x) => <TheSuKien key={x.id} x={x} ht={ht} />)}</div>
                : <BaoCaoThang ds={hien} />}
      {ds && ds.length >= 2000 && <p className="mt-3 text-[12px] text-slate-500">Chỉ hiện 2000 sự kiện đầu — thu hẹp khoảng ngày.</p>}

      {tao && <HopTaoSuKien module={module} congTy={congTy} nguoiDs={nguoiDs} ngay={tao.ngay} dong={() => setTao(null)}
        xong={async (ten) => { setTao(null); setTb(`Đã tạo sự kiện "${ten}".`); await tai(); }} />}
      {huy && <HopHuy x={huy} dong={() => setHuy(null)}
        gui={(ly) => { const x = huy; setHuy(null); lam(x, () => api.post(`/ban-ghi/${x.id}/chuyen-buoc`, { buoc_id: buocHuy.id, ly_do: ly }), `Đã huỷ "${x.tieu_de}".`); }} />}
    </div>
  );
}

/** Nút Hoàn thành / Huỷ của một sự kiện chưa kết thúc. */
function NutXuLy({ x, ht, nho }) {
  if (x.buoc_loai === 'thang' || x.buoc_loai === 'huy') return null;
  const nut = clsx('inline-flex items-center gap-1 rounded-md border font-semibold transition disabled:opacity-50', nho ? 'px-1.5 py-0.5 text-[11.5px]' : 'px-2 py-1 text-[12px]');
  return (
    <span className="inline-flex gap-1">
      {ht.hoanThanh && <button type="button" disabled={!!ht.dang} onClick={() => ht.hoanThanh(x)} className={clsx(nut, 'border-emerald-200 bg-emerald-50 text-emerald-700 hover:bg-emerald-100')}
        aria-label={`Hoàn thành: ${x.tieu_de}`}>{ht.dang === x.id ? <Loader2 className="size-3 animate-spin" aria-hidden /> : <Check className="size-3" aria-hidden />}Hoàn thành</button>}
      {ht.huy && <button type="button" disabled={!!ht.dang} onClick={() => ht.huy(x)} className={clsx(nut, 'border-slate-200 bg-white text-slate-600 hover:border-rose-200 hover:text-rose-700')}
        aria-label={`Huỷ: ${x.tieu_de}`}><X className="size-3" aria-hidden />Huỷ</button>}
    </span>
  );
}

function XemLich({ ds, thang, dauLuoi, ht, taoNgay }) {
  const [chonNgay, setChonNgay] = useState(null);
  const theoNgay = ds.reduce((m, x) => m.set(x.ngay, [...(m.get(x.ngay) || []), x]), new Map());
  const nay = homNay();
  // đủ số tuần chứa cả tháng (4–6 hàng), mỗi hàng đủ 7 ô
  const soTuan = Math.ceil((Math.round((new Date(thang.getFullYear(), thang.getMonth() + 1, 0) - dauLuoi) / 864e5) + 1) / 7);
  const o = Array.from({ length: soTuan * 7 }, (_, i) => cong(dauLuoi, i));
  const ngayChon = chonNgay && theoNgay.get(chonNgay);
  return (
    <div className="space-y-4">
      <div className="the overflow-hidden">
        <div className="grid grid-cols-7 border-b border-slate-200 bg-slate-50 text-center text-[11.5px] font-semibold uppercase text-slate-500">
          {THU_LICH.map((t) => <div key={t} className="py-2">{t}</div>)}</div>
        <div className="grid grid-cols-7">
          {o.map((d) => {
            const k = ymd(d); const sk = theoNgay.get(k) || []; const ngoai = d.getMonth() !== thang.getMonth();
            return (
              <div key={k} className={clsx('group min-h-[104px] border-b border-r border-slate-100 p-1.5', ngoai && 'bg-slate-50/60', chonNgay === k && 'ring-2 ring-inset ring-accent-500')}>
                <div className="mb-1 flex items-center justify-between">
                  <button type="button" onClick={() => setChonNgay(k === chonNgay ? null : k)} aria-label={`Ngày ${ngayVN(k)}: ${sk.length} sự kiện`}
                    className={clsx('so flex size-6 items-center justify-center rounded-full text-[12px] font-semibold', k === nay ? 'bg-accent-600 text-white' : ngoai ? 'text-slate-400' : 'text-slate-700 hover:bg-slate-100')}>{d.getDate()}</button>
                  <button type="button" onClick={() => taoNgay(k)} className="rounded p-0.5 text-slate-300 opacity-0 hover:bg-slate-100 hover:text-accent-700 focus:opacity-100 group-hover:opacity-100"
                    aria-label={`Tạo sự kiện ngày ${ngayVN(k)}`} title="Tạo sự kiện ngày này"><CalendarPlus className="size-3.5" /></button>
                </div>
                <div className="space-y-0.5">
                  {sk.slice(0, 3).map((x) => (
                    <Link key={x.id} to={`/modules/su_kien?record=${x.id}`} title={`${x.gio || ''} ${x.tieu_de}${x.dia_diem ? ` — ${x.dia_diem}` : ''}`}
                      className={clsx('block truncate rounded border px-1 py-0.5 text-[11px] font-medium hover:brightness-95', mauLoai(x.loai),
                        x.buoc_loai === 'huy' && 'line-through opacity-50', x.buoc_loai === 'thang' && 'opacity-60')}>
                      {x.gio && <span className="so mr-0.5 font-semibold">{x.gio}</span>}{x.tieu_de}</Link>))}
                  {sk.length > 3 && <button type="button" onClick={() => setChonNgay(k)} className="text-[11px] font-semibold text-accent-700 hover:underline">+{sk.length - 3} nữa</button>}
                </div>
              </div>);
          })}
        </div>
      </div>
      {chonNgay && (
        <section className="the p-4">
          <h2 className="mb-3 flex items-center gap-2 text-[15px] font-semibold">{THU[new Date(`${chonNgay}T00:00`).getDay()]}, {ngayVN(chonNgay)}
            <span className="so text-[13px] font-normal text-slate-500">{ngayChon?.length || 0} sự kiện</span>
            <button type="button" onClick={() => taoNgay(chonNgay)} className="nut nut-phu ml-auto !h-8 text-[12.5px]"><CalendarPlus className="size-4" aria-hidden />Tạo sự kiện</button></h2>
          {ngayChon ? <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">{ngayChon.map((x) => <TheSuKien key={x.id} x={x} ht={ht} />)}</div>
            : <p className="text-[13px] text-slate-500">Không có sự kiện.</p>}
        </section>)}
    </div>
  );
}

function TheSuKien({ x, ht }) {
  return (
    <article className={clsx('rounded-xl border border-l-4 border-slate-200 bg-white p-3 shadow-[0_1px_2px_rgba(15,23,42,.05)]',
      x.buoc_loai === 'thang' ? 'border-l-emerald-500' : x.buoc_loai === 'huy' ? 'border-l-slate-300 opacity-70' : x.ngay < homNay() ? 'border-l-rose-400' : 'border-l-accent-500')}>
      <div className="flex flex-wrap items-center gap-1.5">
        {x.loai && <span className={clsx('rounded-md border px-1.5 py-0.5 text-[11px] font-semibold', mauLoai(x.loai))}>{x.loai}</span>}
        {x.buoc && <Nhan mau={MAU_BUOC[x.buoc_loai] || 'xam'}>{x.buoc}</Nhan>}
        <span className="so ml-auto text-[12px] font-semibold text-slate-700">{ngayVN(x.ngay).slice(0, 5)}{x.gio && ` · ${x.gio}`}</span>
      </div>
      <Link to={`/modules/su_kien?record=${x.id}`} className="mt-1.5 block text-[14px] font-semibold text-slate-900 hover:text-accent-700 hover:underline">{x.tieu_de}</Link>
      <div className="mt-1.5 space-y-1 text-[12.5px] text-slate-600">
        {(x.dia_diem || x.khach?.dia_chi) && <p className="flex gap-1"><MapPin className="mt-0.5 size-3.5 shrink-0 text-slate-400" aria-hidden />{x.dia_diem || x.khach.dia_chi}</p>}
        {x.goc && <p className="truncate">Deal: <Link to={`/modules/${x.goc.module}?record=${x.goc.id}`} className="text-accent-700 hover:underline"><span className="so">#{x.goc.so}</span> {x.goc.tieu_de}</Link></p>}
        {x.khach && <p className="flex flex-wrap items-center gap-x-2">{x.khach.ten}{x.khach.sdt && <a href={`tel:${x.khach.sdt}`} className="so inline-flex items-center gap-1 hover:text-accent-700"><Phone className="size-3" aria-hidden />{x.khach.sdt}</a>}</p>}
        <p className="text-slate-500">Phụ trách: <span className="text-slate-700">{x.phu_trach || 'Chưa giao'}</span>{x.goc?.sale && <> · Sale: <span className="text-slate-700">{x.goc.sale}</span></>}</p>
      </div>
      <div className="mt-2"><NutXuLy x={x} ht={ht} /></div>
    </article>
  );
}

function XemDanhSach({ ds, ht }) {
  const theoNgay = [...ds.reduce((m, x) => m.set(x.ngay, [...(m.get(x.ngay) || []), x]), new Map()).entries()];
  const nay = homNay();
  return (
    <div className="the overflow-x-auto">
      <table className="w-full min-w-[1120px] border-collapse text-[13px]">
        <thead>
          <tr className="bg-slate-50 text-left text-[11px] font-semibold uppercase tracking-wide text-slate-500">
            <th className="w-16 px-3 py-2.5">Giờ</th><th className="w-24 px-2">Loại</th><th className="px-2">Sự kiện</th><th className="px-2">Deal</th>
            <th className="px-2">Khách</th><th className="px-2">Địa điểm</th><th className="px-2">Sale</th><th className="px-2">Phụ trách</th><th className="px-2">Trạng thái</th><th className="w-44 px-3" /></tr>
        </thead>
        {theoNgay.map(([ngay, o]) => {
          const d = new Date(`${ngay}T00:00`);
          return (
            <tbody key={ngay} className="border-t border-slate-200">
              <tr className={clsx(ngay === nay ? 'bg-amber-50' : ngay < nay ? 'bg-slate-50/60' : 'bg-accent-50/40')}>
                <td colSpan={10} className="px-3 py-1.5 text-[12.5px] font-semibold text-slate-800">
                  {THU[d.getDay()]}, {ngayVN(ngay)}{ngay === nay && <span className="ml-2 text-amber-700">Hôm nay</span>}
                  <span className="so ml-2 font-normal text-slate-500">{o.length} sự kiện</span></td></tr>
              {o.map((x) => (
                <tr key={x.id} className="border-t border-slate-100 align-top hover:bg-slate-50/60">
                  <td className="so px-3 py-2.5 font-semibold text-slate-900">{x.gio || '—'}</td>
                  <td className="px-2 py-2.5">{x.loai ? <span className={clsx('rounded-md border px-1.5 py-0.5 text-[11.5px] font-semibold', mauLoai(x.loai))}>{x.loai}</span> : '—'}</td>
                  <td className="px-2 py-2.5"><Link to={`/modules/su_kien?record=${x.id}`} className="font-semibold text-slate-900 hover:text-accent-700 hover:underline">{x.tieu_de}</Link></td>
                  <td className="max-w-[200px] px-2 py-2.5">{x.goc
                    ? <Link to={`/modules/${x.goc.module}?record=${x.goc.id}`} className="line-clamp-2 text-accent-700 hover:underline"><span className="so">#{x.goc.so}</span> {x.goc.tieu_de}</Link> : '—'}</td>
                  <td className="px-2 py-2.5">{x.khach ? <>
                    <span className="block font-medium">{x.khach.ten}</span>
                    {x.khach.sdt && <a href={`tel:${x.khach.sdt}`} className="so inline-flex items-center gap-1 text-[12px] text-slate-600 hover:text-accent-700"><Phone className="size-3" aria-hidden />{x.khach.sdt}</a>}</> : <span className="text-slate-400">—</span>}</td>
                  <td className="max-w-[200px] px-2 py-2.5 text-slate-700">{(x.dia_diem || x.khach?.dia_chi)
                    ? <span className="inline-flex gap-1"><MapPin className="mt-0.5 size-3.5 shrink-0 text-slate-400" aria-hidden /><span className="line-clamp-2">{x.dia_diem || x.khach.dia_chi}</span></span> : '—'}</td>
                  <td className="px-2 py-2.5 text-slate-700">{x.goc?.sale || '—'}</td>
                  <td className="px-2 py-2.5 text-slate-700">{x.phu_trach || <span className="text-slate-400">Chưa giao</span>}</td>
                  <td className="px-2 py-2.5">{x.buoc ? <Nhan mau={MAU_BUOC[x.buoc_loai] || 'xam'}>{x.buoc}</Nhan> : '—'}</td>
                  <td className="px-3 py-2.5 text-right"><NutXuLy x={x} ht={ht} nho /></td>
                </tr>))}
            </tbody>);
        })}
      </table>
    </div>
  );
}

/** Báo cáo tháng như QLCV1: theo người phụ trách × loại sự kiện, kèm hoàn thành / huỷ. */
function BaoCaoThang({ ds }) {
  const loai = [...new Set(ds.map((x) => x.loai || 'Khác'))];
  const nguoi = [...ds.reduce((m, x) => { const k = x.phu_trach || 'Chưa giao'; return m.set(k, [...(m.get(k) || []), x]); }, new Map()).entries()]
    .sort((a, b) => b[1].length - a[1].length);
  const dem = (o, f) => o.filter(f).length;
  const dong = (ten, o, dam) => (
    <tr key={ten} className={clsx('border-t border-slate-100', dam && 'bg-slate-50 font-semibold')}>
      <td className="px-4 py-2.5">{ten}</td>
      {loai.map((l) => <td key={l} className="so px-3 text-right">{dem(o, (x) => (x.loai || 'Khác') === l) || ''}</td>)}
      <td className="so px-3 text-right font-semibold">{o.length}</td>
      <td className="so px-3 text-right text-emerald-700">{dem(o, (x) => x.buoc_loai === 'thang')}</td>
      <td className="so px-3 text-right text-rose-700">{dem(o, (x) => x.buoc_loai === 'huy')}</td>
    </tr>);
  return (
    <div className="the overflow-x-auto">
      <table className="w-full min-w-[560px] text-[13px]">
        <thead><tr className="bg-slate-50 text-left text-[11px] font-semibold uppercase tracking-wide text-slate-500">
          <th className="px-4 py-2.5">Người phụ trách</th>{loai.map((l) => <th key={l} className="px-3 text-right">{l}</th>)}
          <th className="px-3 text-right">Tổng</th><th className="px-3 text-right">Hoàn thành</th><th className="px-3 text-right">Huỷ</th></tr></thead>
        <tbody>{nguoi.map(([ten, o]) => dong(ten, o))}{dong('Tổng', ds, true)}</tbody>
      </table>
    </div>
  );
}

function HopHuy({ x, dong, gui }) {
  const [ly, setLy] = useState('');
  return (
    <HopThoai tieuDe="Huỷ sự kiện?" moTa={x.tieu_de} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Không</button>
        <button onClick={() => gui(ly.trim())} disabled={!ly.trim()} className="nut nut-huy"><X className="size-4" aria-hidden />Huỷ sự kiện</button></>}>
      <label className="block"><span className="nhan-truong">Lý do huỷ *</span>
        <textarea autoFocus value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} rows={3} placeholder="Khách dời lịch, chưa có hàng…" className="o-nhap !h-auto py-2" /></label>
    </HopThoai>
  );
}

/** Tạo sự kiện: gắn deal (tao_su_kien_tu_the — nối với deal) hoặc không (thẻ module Sự kiện). Trường loại / giờ / địa điểm của module. */
function HopTaoSuKien({ module, congTy, nguoiDs, ngay, dong, xong }) {
  const { toi } = useAuth();
  const truong = useTruong(module.id);
  const T = useMemo(() => ({ loai: truong.find((t) => t.kieu === 'chon_mot'), gio: truong.find((t) => /^giờ/i.test(t.ten)), dd: truong.find((t) => /^địa điểm/i.test(t.ten)) }), [truong]);
  const [f, setF] = useState({ tieu_de: '', ngay, gio: '', loai: '', dia_diem: '', phu_trach_id: toi?.nhan_vien?.id || '', mo_ta: '' });
  const [deal, setDeal] = useState(null);
  const [q, setQ] = useState('');
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.value }));
  useEffect(() => {
    if (deal || !q.trim()) { setKq(null); return undefined; }
    const t = setTimeout(() => api.get('/ban-ghi/tim', { params: { module: 'crm', q } }).then((r) => setKq(r.data.filter((b) => b.cong_ty_id === congTy.id))).catch(() => setKq([])), 250);
    return () => clearTimeout(t);
  }, [q, deal, congTy.id]);
  const chonDeal = (b) => { setDeal(b); setF((x) => ({ ...x, tieu_de: x.tieu_de || b.tieu_de })); };
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      const tr = Object.fromEntries([[T.loai?.id, f.loai], [T.gio?.id, f.gio], [T.dd?.id, f.dia_diem.trim()]].filter(([k, v]) => k && v));
      const than = { tieu_de: f.tieu_de.trim(), han_chot: f.ngay, phu_trach_id: f.phu_trach_id || null, mo_ta: f.mo_ta.trim() || null, ...(Object.keys(tr).length && { truong: tr }) };
      if (deal) await api.post(`/hanh-trinh/${deal.id}/su-kien`, than);
      else await api.post('/ban-ghi', { cong_ty_id: congTy.id, module_id: module.id, ...than });
      xong(than.tieu_de);
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Tạo sự kiện" moTa="Khảo sát, lắp đặt, bàn giao, bảo hành, gặp khách… Gắn deal để thấy khách, SĐT, sale ngay trên lịch." dong={dong} rong="max-w-xl"
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button form="tao-su-kien" disabled={dang || !f.tieu_de.trim() || !f.ngay} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Tạo sự kiện</button></>}>
      <form id="tao-su-kien" onSubmit={gui} className="space-y-3">
        <BaoLoi>{loi}</BaoLoi>
        <div>
          <span className="nhan-truong">Deal (không bắt buộc)</span>
          {deal ? (
            <div className="flex items-center gap-2 rounded-lg border border-accent-200 bg-accent-50 px-3 py-2 text-[13px]">
              <span className="so text-slate-500">#{deal.so}</span><span className="min-w-0 flex-1 truncate font-semibold">{deal.tieu_de}</span>
              <button type="button" onClick={() => { setDeal(null); setQ(''); }} className="rounded p-1 text-slate-500 hover:bg-white" aria-label="Bỏ deal"><X className="size-4" /></button></div>
          ) : (<>
            <label className="relative block"><Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
              <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tìm deal theo tên khách, SĐT, #số" aria-label="Tìm deal" className="o-nhap pl-9" /></label>
            {kq && <ul className="mt-1 max-h-40 divide-y divide-slate-100 overflow-y-auto rounded-lg border border-slate-200">
              {kq.map((b) => <li key={b.id}><button type="button" onClick={() => chonDeal(b)} className="flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50">
                <span className="so text-slate-500">#{b.so}</span><span className="min-w-0 flex-1 truncate font-medium">{b.tieu_de}</span>{b.buoc && <Nhan>{b.buoc}</Nhan>}</button></li>)}
              {!kq.length && <li className="px-3 py-2 text-[13px] text-slate-500">Không tìm thấy deal ở công ty này.</li>}</ul>}
          </>)}
        </div>
        <label className="block"><span className="nhan-truong">Tiêu đề *</span>
          <input autoFocus value={f.tieu_de} onChange={dat('tieu_de')} maxLength={300} placeholder="Vd: Lắp tủ bếp nhà chị Lan" className="o-nhap" /></label>
        <div className="grid gap-3 sm:grid-cols-3">
          <label className="block"><span className="nhan-truong">Ngày *</span><ONgay value={f.ngay} onChange={dat('ngay')} className="o-nhap" /></label>
          {T.gio && <label className="block"><span className="nhan-truong">Giờ</span><input type="time" value={f.gio} onChange={dat('gio')} className="o-nhap" /></label>}
          {T.loai && <label className="block"><span className="nhan-truong">{T.loai.ten}</span>
            <select value={f.loai} onChange={dat('loai')} className="o-nhap"><option value="">— Chưa chọn —</option>{(T.loai.lua_chon || []).map((l) => <option key={l} value={l}>{l}</option>)}</select></label>}
        </div>
        {T.dd && <label className="block"><span className="nhan-truong">Địa điểm</span>
          <input value={f.dia_diem} onChange={dat('dia_diem')} maxLength={1000} placeholder={deal ? 'Bỏ trống = địa chỉ khách của deal' : 'Địa chỉ'} className="o-nhap" /></label>}
        <label className="block"><span className="nhan-truong">Người phụ trách</span>
          <select value={f.phu_trach_id} onChange={dat('phu_trach_id')} className="o-nhap"><option value="">— Chưa giao —</option>
            {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Ghi chú</span>
          <textarea value={f.mo_ta} onChange={dat('mo_ta')} maxLength={5000} rows={2} className="o-nhap !h-auto py-2" /></label>
      </form>
    </HopThoai>
  );
}
