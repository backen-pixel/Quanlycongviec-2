/**
 * Sự kiện (256–257) — theo bố cục QLCV1 /crm/events (EventsFeedPage): thẻ module Sự kiện của công ty (khảo sát, lắp đặt, bàn giao…).
 *  · Đầu trang: chip khối (Tất cả / Chung / module của deal gốc), Bảng lắp / lấy hàng, Lịch nghỉ, kiểu xem Lịch · Feed · Danh sách ·
 *    Báo cáo tháng · Loại, Xuất Excel, Tạo sự kiện.
 *  · Thanh lọc: tìm + Bộ lọc (HopLoc: loại, trạng thái, thời gian, khoảng ngày, người tạo / phụ trách) + Xoá lọc.
 *  · Lịch: tháng (CN đầu tuần), 3 mức Ẩn / Thu gọn (chấm màu) / Mở rộng (tên sự kiện), + tạo theo ngày, bấm ngày xem chi tiết ngày;
 *    dưới lịch là feed sự kiện của tháng. Feed: thẻ sự kiện 2 cột. Danh sách: bảng sắp theo cột. Báo cáo tháng: theo nhân viên.
 *  · Thẻ sự kiện như QLCV1: người tạo / phụ trách / giờ tạo, trạng thái, Hoàn thành / Sửa / Huỷ (lý do) / Xoá, khối, ô ngày, giờ bắt đầu —
 *    kết thúc, địa điểm, deal, khách, ghi chú, người tham gia đã xác nhận / từ chối, Xác nhận / Từ chối của tôi, ▶ Bắt đầu, bình luận.
 *  · Loại: lựa chọn của trường "Loại sự kiện" (thêm / bỏ — chỉ quản trị lưu được, SQL kiểm).
 * Trạng thái = giai đoạn thẻ (Lên lịch → Đã xác nhận → Đang thực hiện → Hoàn thành / Huỷ). Khách / SĐT chỉ khi xem được deal gốc.
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Ban, BarChart3, Calendar, CalendarPlus, CalendarRange, Check, CheckCircle2, ChevronLeft, ChevronRight, Clock, Edit3, FileSpreadsheet,
  List, Loader2, MapPin, MessageSquare, Plus, Search, Send, Settings, Table2, Trash2, Users, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { ymd } from '../lib/lich';
import { useModules } from '../lib/module';
import { BaoLoi, ChuCai, HopThoai } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import ONgay from '../components/ONgay';
import { useTruong } from '../components/module/KhoiTruong';

const DOW = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
const DOW_LUOI = [...DOW.slice(1), DOW[0]];   // lưới lịch bắt đầu Thứ 2 như lịch CRM
const thuTu = (d) => (d.getDay() + 6) % 7;
const cong = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const ngay0 = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return d; };
// như QLCV1 EVENTS_TIME_PRESETS
const MOC = [['', 'Tất cả'], ['hom_nay', 'Hôm nay'], ['tuan', 'Tuần này'], ['tuan_truoc', 'Tuần trước'], ['thang', 'Tháng này'],
  ['thang_truoc', 'Tháng trước'], ['quy', 'Quý này'], ['nam', 'Năm này'], ['tuy', 'Tùy chỉnh…']];
function khoangMoc(k, tuy) {
  const n = ngay0(); const t2 = cong(n, -((n.getDay() + 6) % 7)); const y = n.getFullYear(); const m = n.getMonth();
  switch (k) {
    case 'hom_nay': return [ymd(n), ymd(n)];
    case 'tuan': return [ymd(t2), ymd(cong(t2, 6))];
    case 'tuan_truoc': return [ymd(cong(t2, -7)), ymd(cong(t2, -1))];
    case 'thang': return [ymd(new Date(y, m, 1)), ymd(new Date(y, m + 1, 0))];
    case 'thang_truoc': return [ymd(new Date(y, m - 1, 1)), ymd(new Date(y, m, 0))];
    case 'quy': { const q = Math.floor(m / 3) * 3; return [ymd(new Date(y, q, 1)), ymd(new Date(y, q + 3, 0))]; }
    case 'nam': return [ymd(new Date(y, 0, 1)), ymd(new Date(y, 11, 31))];
    case 'tuy': return tuy;
    default: return [ymd(cong(n, -365)), ymd(cong(n, 400))];   // "Tất cả" (giới hạn 800 ngày của lich_su_kien)
  }
}
// loại sự kiện: biểu tượng + màu như bảng event_types của QLCV1 (theo tên; loại tự thêm lấy màu theo thứ tự)
const BIEU = { 'Lắp đặt': '🔧', 'Khảo sát': '📐', 'Bàn giao': '🤝', 'Bảo hành': '🛡️', 'Gặp khách': '☕', 'Lấy hàng': '📦', 'Giao hàng': '🚚', 'Nghiệm thu': '✅' };
const MAU = { 'Lắp đặt': '#7C3AED', 'Khảo sát': '#0284C7', 'Bàn giao': '#059669', 'Bảo hành': '#D97706', 'Gặp khách': '#E11D48', 'Lấy hàng': '#4F46E5', 'Giao hàng': '#0D9488' };
const PALETTE = ['#2563EB', '#DB2777', '#65A30D', '#EA580C', '#9333EA', '#0891B2'];
const bieu = (l) => BIEU[l] || '📋';
const mauLoai = (l, ds = []) => MAU[l] || (l ? PALETTE[Math.max(0, ds.indexOf(l)) % PALETTE.length] : '#64748B');
// trạng thái = giai đoạn: màu theo loại giai đoạn (như STATUS_MAP QLCV1: Dự kiến xanh, Áp dụng vàng, Hoàn thành xanh lá, Đã hủy đỏ)
const MAU_TT = { bat_dau: 'bg-blue-100 text-blue-700', thuong: 'bg-amber-100 text-amber-700', thang: 'bg-emerald-100 text-emerald-700', huy: 'bg-red-100 text-red-700' };
const doc = (k, md) => { try { return localStorage.getItem(k) ?? md; } catch { return md; } };
const ghi = (k, v) => { try { localStorage.setItem(k, v); } catch { /* riêng tư */ } };
const LOC_TRONG = { loai: '', buoc: '', nguoi: '', moc: '' };
const ketThuc = (x) => x.buoc_loai === 'thang' || x.buoc_loai === 'huy';
const khoiCua = (x) => (x.goc ? x.goc.module : 'chung');
const tenKhoi = (x) => (x.goc ? x.goc.module_ten || x.goc.module : 'Chung');
const nhanNgay = (x) => (x.ngay === homNay() ? 'Hôm nay' : ngayVN(x.ngay));
const chuGio = (x) => `${nhanNgay(x)}${x.gio ? `, ${x.gio}` : ''}${x.gio_ket_thuc ? ` — ${x.gio_ket_thuc}` : ''}`;

export default function LichHen() {
  const { congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  if (!congTy || !dsModule) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  const module = dsModule.find((m) => m.ma === 'su_kien');
  if (!module) return <div className="p-8"><BaoLoi>Công ty chưa dùng mục Sự kiện — bật ở Cấu hình công ty.</BaoLoi></div>;
  return <Trang key={congTy.id} congTy={congTy} module={module} />;
}

function Trang({ congTy, module }) {
  const { toi, coQuyen, laQuanTriHst } = useAuth();
  const coTao = coQuyen('su_kien.tao', congTy.id) || laQuanTriHst(congTy.he_sinh_thai_id);   // vòng 12 S12: thiếu quyền thì hộp nói rõ
  const toiId = toi?.nhan_vien?.id;
  const truong = useTruong(module.id);
  const truongLoai = truong.find((t) => t.kieu === 'chon_mot');
  const dsLoaiCaiDat = truongLoai?.lua_chon || [];
  const [xem, setXem] = useState(() => doc('su-kien.xem', 'lich'));
  const [cheLich, setCheLich] = useState(() => doc('su-kien.lich', 'full'));
  const [thang, setThang] = useState(() => { const d = new Date(); return new Date(d.getFullYear(), d.getMonth(), 1); });
  const [tuy, setTuy] = useState(() => khoangMoc('thang'));
  const [ngayChon, setNgayChon] = useState(null);
  const [khoi, setKhoi] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState('');
  const [hop, setHop] = useState(null);         // { ngay } tạo | { x } sửa
  const [huy, setHuy] = useState(null);
  const [xoa, setXoa] = useState(null);
  const [nguoiDs, setNguoiDs] = useState([]);
  const datXem = (k) => { setXem(k); ghi('su-kien.xem', k); };
  const datCheLich = (k) => { setCheLich(k); ghi('su-kien.lich', k); };
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const buoc = useMemo(() => (module.buoc || []).filter((b) => b.dang_hoat_dong !== false).sort((a, b) => a.thu_tu - b.thu_tu), [module.buoc]);
  const buocXong = buoc.find((b) => b.loai === 'thang'); const buocHuy = buoc.find((b) => b.loai === 'huy');
  const buocBatDau = buoc.find((b) => b.loai === 'thuong' && /đang/i.test(b.ten)) || buoc.filter((b) => b.loai === 'thuong').at(-1);

  // khoảng tải: Lịch / Báo cáo theo tháng (lưới lịch từ CN đầu tuần chứa ngày 1 tới T7 cuối tháng); Feed / Danh sách theo mốc thời gian
  const theoThang = xem === 'lich' || xem === 'bao_cao';
  const cuoiThang = new Date(thang.getFullYear(), thang.getMonth() + 1, 0);
  const [tu, den] = theoThang
    ? [ymd(cong(thang, -thuTu(thang))), ymd(cong(cuoiThang, 6 - thuTu(cuoiThang)))]
    : khoangMoc(loc.moc, tuy);
  const tai = useCallback(() => {
    if (!tu || !den || den < tu) return;
    api.get('/theo-doi-module/lich-su-kien', { params: { cong_ty_id: congTy.id, tu, den } })
      .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  }, [congTy.id, tu, den]);
  useEffect(() => { setDs(null); tai(); }, [tai]);
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);

  const lam = async (id, fn, xong) => { setDang(id); setLoi(''); setTb(''); try { await fn(); if (xong) setTb(xong); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); } };
  const ht = {
    dang, toiId, dsLoai: dsLoaiCaiDat,
    hoanThanh: buocXong && ((x) => window.confirm(`Đánh dấu hoàn thành sự kiện «${x.tieu_de}»?`)
      && lam(x.id, () => api.post(`/ban-ghi/${x.id}/chuyen-buoc`, { buoc_id: buocXong.id }), `Đã hoàn thành "${x.tieu_de}".`)),
    batDau: buocBatDau && ((x) => lam(x.id, () => api.post(`/ban-ghi/${x.id}/chuyen-buoc`, { buoc_id: buocBatDau.id }), `"${x.tieu_de}" chuyển sang ${buocBatDau.ten}.`)),
    phanHoi: (x, tt) => lam(x.id, () => api.post(`/theo-doi-module/su-kien/${x.id}/phan-hoi`, { trang_thai: tt })),
    sua: (x) => setHop({ x }), huy: buocHuy && setHuy, xoa: setXoa,
  };

  const tat = ds || [];
  const dsKhoi = useMemo(() => [...new Map(tat.map((x) => [khoiCua(x), tenKhoi(x)])).entries()], [tat]);
  const q = tim.trim().toLowerCase();
  const hien = tat.filter((x) => (!khoi || khoiCua(x) === khoi) && (!loc.loai || x.loai === loc.loai) && (!loc.buoc || x.buoc_id === loc.buoc)
    && (!loc.nguoi || x.phu_trach_id === loc.nguoi || x.nguoi_tao_id === loc.nguoi)
    && (!q || [x.tieu_de, x.dia_diem, x.mo_ta, x.goc?.tieu_de, x.goc && `#${x.goc.so}`, x.khach?.ten, x.khach?.sdt, x.phu_trach, x.nguoi_tao].some((s) => s?.toLowerCase().includes(q))));
  const trongThang = hien.filter((x) => x.ngay >= ymd(thang) && x.ngay <= ymd(cuoiThang));
  const dsXem = theoThang ? trongThang : hien;
  const chip = [
    loc.loai && { khoa: 'loai', nhan: `${bieu(loc.loai)} ${loc.loai}`, bo: () => datLoc({ loai: '' }) },
    loc.buoc && { khoa: 'buoc', nhan: buoc.find((b) => b.id === loc.buoc)?.ten || '…', bo: () => datLoc({ buoc: '' }) },
    loc.nguoi && { khoa: 'nguoi', nhan: nguoiDs.find((n) => n.id === loc.nguoi)?.ho_ten || '…', bo: () => datLoc({ nguoi: '' }) },
    !theoThang && loc.moc && { khoa: 'moc', nhan: loc.moc === 'tuy' ? `${ngayVN(tuy[0])} → ${ngayVN(tuy[1])}` : MOC.find(([k]) => k === loc.moc)[1], bo: () => datLoc({ moc: '' }) },
  ].filter(Boolean);
  const coLoc = chip.length > 0 || !!q || !!khoi;
  const xoaLoc = () => { setLoc(LOC_TRONG); setTim(''); setKhoi(''); };

  async function xuatExcel() {
    const XL = await import('xlsx');
    const hang = xem === 'bao_cao'
      ? [['#', 'Nhân viên', 'Đã tạo', 'Được giao', 'Tổng'], ...theoNhanVien(trongThang).map((r, i) => [i + 1, r.ten, r.tao, r.giao, r.tong])]
      : [['Ngày', 'Giờ', 'Đến', 'Loại', 'Tiêu đề', 'Khối', 'Trạng thái', 'Phụ trách', 'Người tạo', 'Deal', 'Khách hàng', 'SĐT', 'Địa điểm', 'Ghi chú'],
        ...dsXem.map((x) => [ngayVN(x.ngay), x.gio || '', x.gio_ket_thuc || '', x.loai || '', x.tieu_de, tenKhoi(x), x.buoc || '', x.phu_trach || '', x.nguoi_tao || '',
          x.goc ? `#${x.goc.so} ${x.goc.tieu_de}` : '', x.khach?.ten || '', x.khach?.sdt || '', x.dia_diem || x.khach?.dia_chi || '', x.mo_ta || ''])];
    const wb = XL.utils.book_new(); XL.utils.book_append_sheet(wb, XL.utils.aoa_to_sheet(hang), xem === 'bao_cao' ? 'Báo cáo tháng' : 'Sự kiện');
    XL.writeFile(wb, xem === 'bao_cao' ? `bao-cao-su-kien-${ymd(thang).slice(0, 7)}.xlsx` : `su-kien-${tu}-${den}.xlsx`);
  }

  const nutDau = 'inline-flex h-9 items-center gap-1.5 rounded-lg border px-3 text-[13px] font-semibold shadow-sm transition';
  return (
    <div className="space-y-4 p-4 md:p-8">
      <BaoLoi>{loi}</BaoLoi>
      {/* Đầu trang như QLCV1 */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold text-slate-900"><Calendar className="size-6 text-accent-600" aria-hidden />Sự kiện</h1>
          <p className="mt-0.5 flex flex-wrap items-center gap-2 text-[13px] text-slate-500">
            <span className="so">{dsXem.length} sự kiện{theoThang ? ` — tháng ${thang.getMonth() + 1}/${thang.getFullYear()}` : ` — ${ngayVN(tu)} → ${ngayVN(den)}`}</span>
            {!theoThang && loc.moc && <span className="inline-flex items-center gap-1 rounded-md border border-violet-200 bg-violet-100 px-2 py-0.5 text-[11px] font-medium text-violet-700">
              <Clock className="size-3" aria-hidden />{chip.find((c) => c.khoa === 'moc')?.nhan}
              <button type="button" onClick={() => datLoc({ moc: '' })} className="ml-0.5 hover:text-violet-900" aria-label="Bỏ lọc thời gian"><X className="size-3" /></button></span>}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          {dsKhoi.length > 1 && (
            <div className="flex max-w-full flex-wrap items-center gap-1 rounded-lg border border-slate-200 bg-white p-1 shadow-sm" role="group" aria-label="Lọc theo khối">
              {[['', 'Tất cả'], ...dsKhoi].map(([k, t]) => (   /* docs/05 mục 14: không dùng emoji làm biểu tượng */
                <button key={k || 'tat_ca'} type="button" onClick={() => setKhoi(k)} aria-pressed={khoi === k}
                  className={clsx('h-7 rounded-md border px-2.5 text-[12px] font-medium transition', khoi === k ? 'border-amber-300 bg-amber-100 text-amber-900' : 'border-transparent text-slate-600 hover:bg-slate-50')}>{t}</button>))}
            </div>)}
          <button type="button" onClick={() => datXem('ds')} className={clsx(nutDau, 'border-emerald-200 bg-emerald-50 text-emerald-900 hover:bg-emerald-100')}>
            <Table2 className="size-4 text-emerald-700" aria-hidden />Bảng lắp / lấy hàng</button>
          <Link to="/leave" className={clsx(nutDau, 'border-purple-200 bg-purple-50 text-purple-800 hover:bg-purple-100')}><CalendarRange className="size-4 text-purple-600" aria-hidden />Lịch nghỉ</Link>
          <div className="flex max-w-full flex-wrap rounded-lg bg-slate-100 p-0.5" role="tablist" aria-label="Kiểu xem">
            {[['lich', 'Lịch', Calendar], ['feed', 'Feed', List], ['ds', 'Danh sách', Table2], ['bao_cao', 'Báo cáo tháng', BarChart3], ['loai', 'Loại', Settings]].map(([k, t, Icon]) => (
              <button key={k} role="tab" aria-selected={xem === k} onClick={() => datXem(k)}
                className={clsx('flex items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] font-medium transition', xem === k ? 'bg-white text-accent-700 shadow' : 'text-slate-500 hover:text-slate-700')}>
                <Icon className="size-4" aria-hidden />{t}</button>))}
          </div>
          {xem !== 'loai' && <button type="button" onClick={xuatExcel} disabled={!dsXem.length} className={clsx(nutDau, 'border-emerald-300 bg-white text-emerald-700 hover:bg-emerald-50 disabled:opacity-50')}>
            <FileSpreadsheet className="size-4" aria-hidden />Xuất Excel</button>}
          <button type="button" onClick={() => setHop({ ngay: homNay() })} className="nut nut-chinh !h-9"><Plus className="size-4" aria-hidden />Tạo sự kiện</button>
        </div>
      </div>
      {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}

      {xem === 'loai' ? <QuanLyLoai module={module} truong={truong} ds={tat} />
        : xem === 'bao_cao' ? <BaoCaoThang ds={trongThang} thang={thang} doiThang={setThang} />
          : (
            <div className="rounded-xl border border-slate-200 bg-white shadow-sm">
              {/* Thanh lọc gọn như QLCV1 */}
              <div className="flex flex-wrap items-center gap-1.5 border-b border-slate-200/60 bg-slate-50/40 px-2.5 py-1.5">
                <label className={clsx('relative flex min-w-[12rem] max-w-md flex-1 items-center rounded-md border', q ? 'border-violet-300 bg-violet-50/80' : 'border-slate-200 bg-white')}>
                  <Search className={clsx('pointer-events-none absolute left-2 size-3.5', q ? 'text-violet-600' : 'text-slate-400')} aria-hidden />
                  <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm sự kiện…" aria-label="Tìm sự kiện"
                    className="h-8 w-full bg-transparent pl-7 pr-2 text-[12.5px] font-medium outline-none placeholder:text-slate-400" /></label>
                <HopLoc khoa="su-kien" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
                  <div className="space-y-2.5">
                    <label className="block"><span className="nhan-truong">Loại sự kiện</span>
                      <select value={loc.loai} onChange={(e) => datLoc({ loai: e.target.value })} className="o-nhap !h-9 text-[13px]">
                        <option value="">Tất cả loại</option>{dsLoaiCaiDat.map((l) => <option key={l} value={l}>{bieu(l)} {l}</option>)}</select></label>
                    <label className="block"><span className="nhan-truong">Trạng thái</span>
                      <select value={loc.buoc} onChange={(e) => datLoc({ buoc: e.target.value })} className="o-nhap !h-9 text-[13px]">
                        <option value="">Tất cả</option>{buoc.map((b) => <option key={b.id} value={b.id}>{b.ten}</option>)}</select></label>
                    {!theoThang && <>
                      <label className="block"><span className="nhan-truong">Thời gian</span>
                        <select value={loc.moc} onChange={(e) => datLoc({ moc: e.target.value })} className="o-nhap !h-9 text-[13px]">
                          {MOC.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
                      {loc.moc === 'tuy' && <div className="grid grid-cols-2 gap-2">
                        <label className="block"><span className="nhan-truong">Từ ngày</span><ONgay value={tuy[0]} onChange={(e) => setTuy(([, b]) => [e.target.value, b])} className="o-nhap !h-9" /></label>
                        <label className="block"><span className="nhan-truong">Đến ngày</span><ONgay value={tuy[1]} onChange={(e) => setTuy(([a]) => [a, e.target.value])} className="o-nhap !h-9" /></label></div>}
                    </>}
                    <label className="block"><span className="nhan-truong">Người tạo / phụ trách</span>
                      <select value={loc.nguoi} onChange={(e) => datLoc({ nguoi: e.target.value })} className="o-nhap !h-9 text-[13px]">
                        <option value="">Tất cả</option>{nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
                  </div>
                </HopLoc>
                {theoThang && <span className="so inline-flex h-8 items-center gap-1 rounded-md border border-slate-200 bg-white px-2 text-[11px] text-slate-600">
                  <Calendar className="size-3.5 text-slate-400" aria-hidden />{ngayVN(tu)} → {ngayVN(den)}</span>}
                {coLoc && <button type="button" onClick={xoaLoc} className="h-8 rounded-md px-2 text-[11px] font-medium text-red-600 hover:bg-red-50">× Xoá lọc</button>}
              </div>

              <div className="space-y-4 p-4">
                {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" /> : <>
                  {xem === 'lich' && (cheLich === 'hidden' ? (
                    <div className="flex items-center justify-between gap-3 rounded-lg border border-blue-100 bg-blue-50 px-3 py-2">
                      <span className="flex items-center gap-2 text-[12px] text-blue-800"><Calendar className="size-3.5" aria-hidden />Lịch đang ẩn — feed có toàn bộ chỗ trống</span>
                      <div className="flex gap-1">
                        <button type="button" onClick={() => datCheLich('compact')} className="h-7 rounded-md border border-blue-200 bg-white px-2.5 text-[11px] font-semibold text-blue-700 hover:bg-blue-50">Thu gọn</button>
                        <button type="button" onClick={() => datCheLich('full')} className="h-7 rounded-md border border-blue-200 bg-white px-2.5 text-[11px] font-semibold text-blue-700 hover:bg-blue-50">Mở rộng</button></div>
                    </div>
                  ) : <LichThangSK ds={hien} thang={thang} doiThang={setThang} che={cheLich} doiChe={datCheLich} ngayChon={ngayChon} chonNgay={setNgayChon}
                        tao={(n) => setHop({ ngay: n })} ht={ht} />)}
                  {xem === 'ds' ? <DanhSach ds={hien} ht={ht} />
                    : (
                      <div>
                        <div className="mb-3 flex items-center justify-between gap-3">
                          <h2 className="flex items-center gap-2 text-[13.5px] font-semibold text-slate-700"><List className="size-4 text-slate-500" aria-hidden />Feed sự kiện
                            <span className="so text-[12px] font-normal text-slate-400">({dsXem.length} sự kiện)</span></h2>
                        </div>
                        {!dsXem.length ? <Trong coLoc={coLoc} xoaLoc={xoaLoc} />
                          : <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">{dsXem.map((x) => <TheSuKien key={x.id} x={x} ht={ht} />)}</div>}
                      </div>)}
                </>}
              </div>
            </div>)}
      {ds && ds.length >= 2000 && <p className="text-[12px] text-slate-500">Chỉ hiện 2000 sự kiện đầu — thu hẹp khoảng thời gian.</p>}

      {hop && <HopSuKien module={module} truong={truong} congTy={congTy} nguoiDs={nguoiDs} hop={hop} toiId={toiId} coTao={coTao} dong={() => setHop(null)}
        xong={async (t) => { setHop(null); setTb(t); await tai(); }} />}
      {huy && <HopLyDo tieuDe="Hủy sự kiện" moTa="Sự kiện sẽ chuyển sang trạng thái «Huỷ» và lưu lý do — không bị xoá khỏi hệ thống." x={huy} nut="Xác nhận hủy"
        dong={() => setHuy(null)} gui={(ly) => { const x = huy; setHuy(null); lam(x.id, () => api.post(`/ban-ghi/${x.id}/chuyen-buoc`, { buoc_id: buocHuy.id, ly_do: ly }), `Đã huỷ "${x.tieu_de}".`); }} />}
      {xoa && <HopLyDo tieuDe="Xóa sự kiện" moTa="Sự kiện chuyển vào thùng rác (khôi phục được ở thẻ). Nhập lý do xoá." x={xoa} nut="Xóa sự kiện" toiThieu={3}
        dong={() => setXoa(null)} gui={(ly) => { const x = xoa; setXoa(null); lam(x.id, () => api.post(`/ban-ghi/${x.id}/xoa`, { ly_do: ly, chan_sdt: false }), `Đã xoá "${x.tieu_de}".`); }} />}
    </div>
  );
}

function Trong({ coLoc, xoaLoc }) {
  return (
    <div className="rounded-xl border border-dashed border-slate-200 bg-slate-50 px-4 py-10 text-center text-[13px] text-slate-500">
      Không có sự kiện{coLoc ? ' khớp bộ lọc' : ' trong khoảng này'}.
      {coLoc && <button type="button" onClick={xoaLoc} className="ml-1 font-semibold text-accent-700 hover:underline">Xoá lọc</button>}
    </div>
  );
}

/** Lịch tháng như QLCV1 CalendarView: T2 đầu tuần, Ẩn / Thu gọn / Mở rộng, + tạo theo ngày, bấm ngày xem chi tiết. */
function LichThangSK({ ds, thang, doiThang, che, doiChe, ngayChon, chonNgay, tao, ht }) {
  const [sang, setSang] = useState(null);   // id sự kiện đang rê chuột (sáng các ngày của nó — ở đây một ngày)
  const nam = thang.getFullYear(); const t = thang.getMonth();
  const soNgay = new Date(nam, t + 1, 0).getDate();
  const o = [...Array(thuTu(thang)).fill(null), ...Array.from({ length: soNgay }, (_, i) => i + 1)];
  while (o.length % 7) o.push(null);
  const theoNgay = ds.reduce((m, x) => { const d = new Date(`${x.ngay}T00:00`); if (d.getFullYear() === nam && d.getMonth() === t) m.set(d.getDate(), [...(m.get(d.getDate()) || []), x]); return m; }, new Map());
  const nay = new Date(); const thangNay = nay.getFullYear() === nam && nay.getMonth() === t;
  const gon = che === 'compact';
  const ngayDs = ngayChon ? theoNgay.get(ngayChon) || [] : [];
  const soThang = [...theoNgay.values()].reduce((a, x) => a + x.length, 0);
  return (
    <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-sm">
      <div className="flex items-center justify-between gap-3 border-b border-slate-100 bg-gradient-to-r from-blue-50/70 via-white to-blue-50/70 px-4 py-2.5">
        <div className="flex items-center gap-1.5">
          <button type="button" onClick={() => { chonNgay(null); doiThang(new Date(nam, t - 1, 1)); }} className="inline-flex size-8 items-center justify-center rounded-lg text-slate-600 hover:bg-white hover:text-accent-600 hover:shadow-sm" aria-label="Tháng trước"><ChevronLeft className="size-[18px]" /></button>
          <h2 className="so px-2 text-[17px] font-bold text-slate-900">Tháng {t + 1} {nam}</h2>
          <button type="button" onClick={() => { chonNgay(null); doiThang(new Date(nam, t + 1, 1)); }} className="inline-flex size-8 items-center justify-center rounded-lg text-slate-600 hover:bg-white hover:text-accent-600 hover:shadow-sm" aria-label="Tháng sau"><ChevronRight className="size-[18px]" /></button>
          {!thangNay && <button type="button" onClick={() => { chonNgay(null); doiThang(new Date(nay.getFullYear(), nay.getMonth(), 1)); }}
            className="ml-1 hidden h-7 rounded-md border border-blue-200 bg-white px-2.5 text-[11px] font-semibold text-blue-700 hover:bg-blue-50 sm:inline-flex sm:items-center">Hôm nay</button>}
        </div>
        <div className="flex items-center gap-2">
          <span className="hidden text-[11px] text-slate-500 md:inline">{soThang ? `${soThang} sự kiện` : 'Chưa có sự kiện'}</span>
          <div className="flex gap-0.5 rounded-lg bg-slate-100 p-0.5">
            {[['hidden', 'Ẩn', 'Ẩn lịch — dành chỗ cho feed'], ['compact', 'Thu gọn', 'Thu gọn — chỉ hiện chấm màu cho ngày có sự kiện'], ['full', 'Mở rộng', 'Mở rộng — hiện tên sự kiện trong từng ngày']].map(([k, t2, g]) => (
              <button key={k} type="button" onClick={() => doiChe(k)} title={g} aria-pressed={che === k}
                className={clsx('h-7 rounded-md px-2.5 text-[11px] font-semibold transition', che === k ? 'bg-white text-blue-700 shadow-sm ring-1 ring-blue-200' : 'text-slate-600 hover:bg-white')}>{t2}</button>))}
          </div>
        </div>
      </div>
      <div className="p-3 sm:p-4">
        <div className="mb-1 grid grid-cols-7">
          {DOW_LUOI.map((d, i) => <div key={d} className={clsx('py-1.5 text-center text-[11px] font-bold uppercase tracking-wide', i === 6 ? 'text-rose-500' : 'text-slate-500')}>{d}</div>)}
        </div>
        <div className="grid grid-cols-7 gap-1">
          {o.map((ngay, i) => {
            if (!ngay) return <div key={i} className="rounded-lg border border-dashed border-slate-100 bg-slate-50/40" style={{ minHeight: gon ? 44 : 100 }} />;
            const sk = theoNgay.get(ngay) || [];
            const homNayO = thangNay && ngay === nay.getDate();
            const sangO = sang && sk.some((x) => x.id === sang);
            return (
              <div key={i} role="presentation" onClick={() => chonNgay(ngay === ngayChon ? null : ngay)} style={{ minHeight: gon ? 44 : 100 }}
                className={clsx('group relative flex cursor-pointer flex-col overflow-hidden rounded-lg border transition',
                  ngay === ngayChon ? 'border-blue-300 shadow-md ring-2 ring-blue-500 ring-offset-1' : sangO ? 'border-amber-400 bg-amber-50/70 ring-2 ring-amber-300/80' : 'border-slate-200 hover:border-blue-300 hover:shadow-sm',
                  homNayO && !sangO ? 'bg-blue-50/40' : 'bg-white')}>
                <div className={clsx('flex items-center justify-between px-1.5 py-1', !gon && 'border-b border-slate-100')}>
                  <span className={clsx('so inline-flex size-6 shrink-0 items-center justify-center rounded-full text-[12px] font-bold',
                    homNayO ? 'bg-accent-600 text-white shadow-sm' : i % 7 === 6 ? 'text-rose-600' : 'text-slate-800')}>{ngay}</span>
                  {gon && sk.length > 0 && <span className="flex items-center gap-0.5">
                    {sk.slice(0, 4).map((x) => <span key={x.id} className="size-1.5 rounded-full" style={{ backgroundColor: mauLoai(x.loai, ht.dsLoai) }} title={`${x.gio || ''} ${x.tieu_de}`} />)}
                    {sk.length > 4 && <span className="ml-0.5 text-[9px] font-bold text-slate-500">+{sk.length - 4}</span>}</span>}
                  <button type="button" onClick={(e) => { e.stopPropagation(); chonNgay(ngay); tao(ymd(new Date(nam, t, ngay))); }}
                    className={clsx('inline-flex size-5 items-center justify-center rounded text-blue-600 transition hover:bg-blue-50', gon ? 'opacity-0 group-hover:opacity-100 focus:opacity-100' : 'opacity-50 hover:opacity-100')}
                    aria-label={`Tạo sự kiện ngày ${ngay}`} title={`Tạo sự kiện ngày ${ngay}`}><Plus className="size-3.5" /></button>
                </div>
                {!gon && (
                  <div className="min-h-0 flex-1 space-y-0.5 overflow-hidden p-0.5">
                    {sk.slice(0, 3).map((x) => {
                      const m = mauLoai(x.loai, ht.dsLoai);
                      return (
                        <button key={x.id} type="button" onMouseEnter={() => setSang(x.id)} onMouseLeave={() => setSang(null)}
                          onClick={(e) => { e.stopPropagation(); chonNgay(ngay); ht.sua(x); }} title={`${x.tieu_de} — ${x.gio || 'cả ngày'} — Nhấn để sửa`}
                          className={clsx('block w-full truncate rounded px-1 py-0.5 text-left text-[10.5px] font-medium leading-tight transition hover:shadow-sm', x.buoc_loai === 'huy' && 'line-through opacity-60')}
                          style={{ backgroundColor: sang === x.id ? `${m}55` : `${m}22`, color: m }}>
                          {bieu(x.loai)} {x.gio && <span className="so">{x.gio} </span>}{x.tieu_de}</button>);
                    })}
                    {sk.length > 3 && <div className="px-1 text-[10px] font-semibold text-slate-500">+{sk.length - 3} khác</div>}
                  </div>)}
              </div>);
          })}
        </div>
        {ngayChon && (
          <div className="mt-4 border-t pt-4">
            <h3 className="mb-3 flex flex-wrap items-center gap-2 text-[13.5px] font-bold text-slate-800">
              <span>Ngày {ngayChon}/{t + 1}/{nam}</span>
              <span className="rounded-full bg-blue-50 px-2 py-0.5 text-[12px] font-semibold text-blue-700">{ngayDs.length} sự kiện</span>
              <button type="button" onClick={() => tao(ymd(new Date(nam, t, ngayChon)))} className="nut nut-phu ml-auto !h-8 text-[12.5px]"><CalendarPlus className="size-4" aria-hidden />Tạo sự kiện</button></h3>
            {ngayDs.length ? <div className="grid grid-cols-1 gap-3 lg:grid-cols-2">{ngayDs.map((x) => <TheSuKien key={x.id} x={x} ht={ht} />)}</div>
              : <p className="rounded-xl border border-dashed border-slate-200 bg-slate-50 py-4 text-center text-[13px] text-slate-400">Không có sự kiện trong ngày này</p>}
          </div>)}
      </div>
    </div>
  );
}

/** Thẻ sự kiện như QLCV1 EventCard. */
function TheSuKien({ x, ht }) {
  const [moBl, setMoBl] = useState(false);
  const xn = x.tham_gia.filter((n) => n.phan_hoi === 'xac_nhan'); const tc = x.tham_gia.filter((n) => n.phan_hoi === 'tu_choi');
  const d = new Date(`${x.ngay}T00:00`);
  const nho = 'rounded p-1 text-slate-400 transition disabled:opacity-40';
  const chuaXong = !ketThuc(x);
  return (
    <div className="flex h-full flex-col rounded-xl border border-slate-200 bg-white shadow-sm transition hover:shadow-md">
      <div className="flex items-start justify-between gap-2 px-3.5 pb-1.5 pt-3">
        <div className="flex min-w-0 items-center gap-2">
          <ChuCai chu={(x.nguoi_tao || '?').charAt(0)} />
          <div className="min-w-0">
            <p className="flex flex-wrap items-center gap-1 text-[12px]"><span className="truncate font-semibold text-slate-900">{x.nguoi_tao || 'Người dùng'}</span><span className="text-slate-400">· tạo</span></p>
            <p className="truncate text-[10.5px] leading-tight text-slate-500">Phụ trách: <span className="font-medium text-slate-700">{x.phu_trach || '—'}</span></p>
            {x.tao_luc && <p className="so text-[10.5px] leading-tight text-slate-400">{new Date(x.tao_luc).toLocaleString('vi-VN', { dateStyle: 'short', timeStyle: 'short' })}</p>}
          </div>
        </div>
        <div className="flex shrink-0 items-center gap-0.5">
          {x.buoc && <span className={clsx('rounded-full px-1.5 py-0.5 text-[10.5px] font-medium', MAU_TT[x.buoc_loai] || MAU_TT.bat_dau)}>{x.buoc}</span>}
          {chuaXong && ht.hoanThanh && x.duoc_sua && <button type="button" onClick={() => ht.hoanThanh(x)} disabled={!!ht.dang} className={clsx(nho, '!text-emerald-600 hover:bg-emerald-50')} title="Hoàn thành sự kiện" aria-label={`Hoàn thành: ${x.tieu_de}`}>
            {ht.dang === x.id ? <Loader2 className="size-3.5 animate-spin" /> : <CheckCircle2 className="size-3.5" />}</button>}
          {x.duoc_sua && <button type="button" onClick={() => ht.sua(x)} className={clsx(nho, 'hover:text-accent-600')} title="Sửa" aria-label={`Sửa: ${x.tieu_de}`}><Edit3 className="size-3.5" /></button>}
          {chuaXong && ht.huy && x.duoc_sua && <button type="button" onClick={() => ht.huy(x)} className={clsx(nho, 'hover:text-amber-600')} title="Hủy sự kiện (kèm lý do)" aria-label={`Huỷ: ${x.tieu_de}`}><Ban className="size-3.5" /></button>}
          {x.duoc_sua && <button type="button" onClick={() => ht.xoa(x)} className={clsx(nho, 'hover:text-red-500')} title="Xóa sự kiện" aria-label={`Xoá: ${x.tieu_de}`}><Trash2 className="size-3.5" /></button>}
        </div>
      </div>
      <div className="px-3.5 pb-1"><span className="rounded-full border border-amber-200 bg-amber-50 px-1.5 py-0.5 text-[10.5px] font-medium text-amber-900" title={`Khối: ${tenKhoi(x)}`}>{tenKhoi(x)}</span></div>
      {x.buoc_loai === 'huy' && x.ly_do && <div className="mx-3.5 mb-1.5 rounded-lg border border-red-200 bg-red-50/70 px-2.5 py-1 text-[11px] text-red-700"><span className="font-semibold">Lý do hủy:</span> {x.ly_do}</div>}
      <div className="flex min-h-0 flex-1 gap-2.5 px-3.5 pb-3">
        <div className="w-12 shrink-0 text-center">
          <div className="rounded-t-md bg-accent-600 py-0.5 text-[9.5px] font-bold uppercase text-white">{DOW[d.getDay()]}</div>
          <div className="rounded-b-md border border-t-0 py-1"><span className="so text-xl font-bold leading-none text-slate-900">{d.getDate()}</span></div>
        </div>
        <div className="min-w-0 flex-1 space-y-1">
          <Link to={`/modules/su_kien?record=${x.id}`} className="line-clamp-2 text-[13px] font-bold leading-snug text-slate-900 hover:text-accent-700 hover:underline" title={x.tieu_de}>
            <span className="mr-1">{bieu(x.loai)}</span>{x.tieu_de}</Link>
          <p className="flex items-center gap-1 text-[11.5px] text-slate-600"><Clock className="size-3 shrink-0 text-slate-400" aria-hidden /><span className="so truncate">{chuGio(x)}</span></p>
          {(x.dia_diem || x.khach?.dia_chi) && <p className="flex items-center gap-1 truncate text-[11.5px] text-slate-600" title={x.dia_diem || x.khach.dia_chi}><MapPin className="size-3 shrink-0 text-slate-400" aria-hidden /><span className="truncate">{x.dia_diem || x.khach.dia_chi}</span></p>}
          {x.goc && <Link to={`/modules/${x.goc.module}?record=${x.goc.id}`} className="inline-flex max-w-full items-center gap-1 truncate rounded border border-accent-200 bg-accent-50 px-1.5 py-0.5 text-[11px] font-semibold text-accent-700 hover:bg-accent-100">
            Deal: <span className="so">#{x.goc.so}</span> <span className="truncate">{x.goc.tieu_de}</span></Link>}
          {x.khach && <p className="truncate text-[11.5px] text-slate-600"><span className="text-slate-500">KH: </span>{x.khach.ten}{x.khach.sdt && <a href={`tel:${x.khach.sdt}`} className="so ml-1 hover:text-accent-700">({x.khach.sdt})</a>}</p>}
          {x.mo_ta && <p className="line-clamp-2 text-[11.5px] text-slate-600">{x.mo_ta}</p>}
          {(xn.length > 0 || tc.length > 0) && (
            <div className="flex items-center gap-3 pt-0.5">
              {[[xn, Check, 'text-emerald-500', 'bg-emerald-100 text-emerald-700'], [tc, X, 'text-red-500', 'bg-red-100 text-red-700']].filter(([a]) => a.length).map(([a, Icon, mauI, mauO], k) => (
                <div key={k} className="flex items-center gap-1"><Icon className={clsx('size-3', mauI)} aria-hidden />
                  <div className="flex -space-x-1">{a.slice(0, 4).map((n) => <span key={n.id} title={n.ho_ten} className={clsx('flex size-5 items-center justify-center rounded-full border border-white text-[9px] font-bold', mauO)}>{n.ho_ten.charAt(0)}</span>)}
                    {a.length > 4 && <span className={clsx('flex size-5 items-center justify-center rounded-full border border-white text-[9px] font-bold', mauO)}>+{a.length - 4}</span>}</div></div>))}
            </div>)}
        </div>
      </div>
      <div className="flex flex-wrap items-center gap-1.5 px-3.5 pb-2">
        {x.toi_trong && chuaXong && !x.toi_phan_hoi && <>
          <button type="button" onClick={() => ht.phanHoi(x, 'xac_nhan')} disabled={!!ht.dang} className="h-7 rounded bg-blue-500 px-2.5 text-[11px] font-bold uppercase tracking-wide text-white hover:bg-blue-600 disabled:opacity-50">Xác nhận</button>
          <button type="button" onClick={() => ht.phanHoi(x, 'tu_choi')} disabled={!!ht.dang} className="h-7 rounded bg-slate-100 px-2.5 text-[11px] font-bold uppercase tracking-wide text-slate-600 hover:bg-slate-200 disabled:opacity-50">Từ chối</button></>}
        {x.toi_phan_hoi === 'xac_nhan' && <button type="button" onClick={() => ht.phanHoi(x, null)} title="Bấm để bỏ" className="flex items-center gap-1 text-[11px] font-medium text-emerald-600"><Check className="size-3" aria-hidden />Đã xác nhận</button>}
        {x.toi_phan_hoi === 'tu_choi' && <button type="button" onClick={() => ht.phanHoi(x, null)} title="Bấm để bỏ" className="flex items-center gap-1 text-[11px] font-medium text-red-500"><X className="size-3" aria-hidden />Đã từ chối</button>}
        {x.buoc_loai === 'bat_dau' && ht.batDau && x.duoc_sua && <button type="button" onClick={() => ht.batDau(x)} disabled={!!ht.dang}
          className="inline-flex h-7 items-center gap-1 rounded border border-amber-200 bg-amber-50 px-2.5 text-[11px] font-semibold text-amber-800 hover:bg-amber-100">▶ Bắt đầu</button>}
        {chuaXong && ht.hoanThanh && x.duoc_sua && <button type="button" onClick={() => ht.hoanThanh(x)} disabled={!!ht.dang}
          className="inline-flex h-7 items-center gap-1 rounded bg-emerald-600 px-2.5 text-[11px] font-bold text-white hover:bg-emerald-700 disabled:opacity-50"><CheckCircle2 className="size-3.5" aria-hidden />Hoàn thành</button>}
        {x.buoc_loai === 'thang' && <span className="inline-flex h-7 items-center gap-1 rounded border border-emerald-200 bg-emerald-50 px-2.5 text-[11px] font-semibold text-emerald-700"><CheckCircle2 className="size-3.5" aria-hidden />Đã hoàn thành</span>}
      </div>
      <div className="mt-auto border-t px-3.5 py-1.5">
        <div className="flex items-center gap-3 text-[11px] text-slate-500">
          <button type="button" onClick={() => setMoBl((v) => !v)} aria-expanded={moBl} className="flex items-center gap-1 hover:text-accent-600"><MessageSquare className="size-3" aria-hidden />Bình luận{x.so_binh_luan > 0 && ` (${x.so_binh_luan})`}</button>
          <span className="flex items-center gap-1" title="Người tham gia"><Users className="size-3" aria-hidden />{x.tham_gia.length}</span>
        </div>
        {moBl && <BinhLuan id={x.id} />}
      </div>
    </div>
  );
}

/** Bình luận gọn dưới thẻ sự kiện (bình luận của thẻ Sự kiện — cùng chỗ với tab Bình luận khi mở thẻ). */
function BinhLuan({ id }) {
  const { toi } = useAuth();
  const [ds, setDs] = useState(null);
  const [nd, setNd] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => api.get(`/ban-ghi/${id}`).then((r) => setDs((r.data.dong_thoi_gian || []).filter((x) => x.loai === 'binh_luan').reverse()))
    .catch((e) => { setDs([]); setLoi(loiCua(e)); }), [id]);
  useEffect(() => { tai(); }, [tai]);
  async function gui() {
    if (!nd.trim()) return;
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${id}/binh-luan`, { noi_dung: nd.trim() }); setNd(''); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mt-2 space-y-1.5">
      {ds === null ? <Loader2 className="size-4 animate-spin text-slate-400" aria-hidden /> : ds.map((c, i) => (
        <div key={c.id || i} className="flex gap-1.5">
          <ChuCai chu={(c.nguoi || c.ho_ten || '?').charAt(0)} co="ti" />
          <div className="min-w-0 flex-1"><span className="text-[11px] font-semibold text-slate-700">{c.nguoi || c.ho_ten}</span>
            <p className="break-words text-[12px] text-slate-600">{c.noi_dung}</p></div>
        </div>))}
      {loi && <p className="text-[11px] text-rose-600" role="alert">{loi}</p>}
      <div className="flex gap-1.5">
        <ChuCai chu={(toi?.nhan_vien?.ho_ten || '?').charAt(0)} co="ti" />
        <input value={nd} onChange={(e) => setNd(e.target.value)} onKeyDown={(e) => e.key === 'Enter' && gui()} maxLength={5000} placeholder="Thêm bình luận..." aria-label="Bình luận"
          className="h-7 flex-1 rounded-lg border border-slate-200 px-2 text-[12px] outline-none focus:ring-2 focus:ring-accent-500/30" />
        <button type="button" onClick={gui} disabled={dang || !nd.trim()} className="h-7 rounded-lg bg-accent-600 px-2 text-white disabled:opacity-50" aria-label="Gửi bình luận">
          {dang ? <Loader2 className="size-3 animate-spin" /> : <Send className="size-3" />}</button>
      </div>
    </div>
  );
}

/** Danh sách như QLCV1 EventListView: sắp theo cột. */
const COT = [['ngay', 'Thời gian'], ['tieu_de', 'Tiêu đề'], ['loai', 'Loại'], ['khoi', 'Khối'], ['buoc', 'Trạng thái'], ['phu_trach', 'Phụ trách'],
  ['nguoi_tao', 'Người tạo'], ['khach', 'Khách hàng'], ['dia_diem', 'Địa điểm']];
const giaTriCot = (x, k) => (k === 'ngay' ? `${x.ngay} ${x.gio || ''}` : k === 'khoi' ? tenKhoi(x) : k === 'khach' ? x.khach?.ten || '' : k === 'dia_diem' ? x.dia_diem || x.khach?.dia_chi || '' : x[k] || '');
function DanhSach({ ds, ht }) {
  const [sap, setSap] = useState(['ngay', 1]);
  const o = [...ds].sort((a, b) => String(giaTriCot(a, sap[0])).localeCompare(String(giaTriCot(b, sap[0])), 'vi') * sap[1]);
  if (!ds.length) return <Trong />;
  return (
    <div className="overflow-x-auto rounded-xl border border-slate-200">
      <table className="w-full min-w-[1100px] text-[12.5px]">
        <thead><tr className="border-b bg-slate-50/80 text-left text-[11px] uppercase tracking-wide text-slate-500">
          {COT.map(([k, t]) => (
            <th key={k} className="px-3 py-2.5" aria-sort={sap[0] === k ? (sap[1] > 0 ? 'ascending' : 'descending') : undefined}>
              <button type="button" onClick={() => setSap(([a, b]) => [k, a === k ? -b : 1])} className="inline-flex items-center gap-1 font-semibold uppercase hover:text-slate-800">
                {t}{sap[0] === k && <span aria-hidden>{sap[1] > 0 ? '▲' : '▼'}</span>}</button></th>))}
          <th className="px-3 text-right">Thao tác</th></tr></thead>
        <tbody>
          {o.map((x) => (
            <tr key={x.id} className="border-b border-slate-100 align-top hover:bg-slate-50/70">
              <td className="so whitespace-nowrap px-3 py-2.5"><span className="font-semibold text-slate-900">{ngayVN(x.ngay)}</span>
                <span className="block text-[11.5px] text-slate-500">{x.gio || 'Cả ngày'}{x.gio_ket_thuc && ` — ${x.gio_ket_thuc}`}</span></td>
              <td className="max-w-[260px] px-3 py-2.5"><Link to={`/modules/su_kien?record=${x.id}`} className="font-semibold text-slate-900 hover:text-accent-700 hover:underline">{x.tieu_de}</Link>
                {x.goc && <Link to={`/modules/${x.goc.module}?record=${x.goc.id}`} className="block truncate text-[11.5px] text-accent-700 hover:underline">Deal #{x.goc.so} {x.goc.tieu_de}</Link>}</td>
              <td className="whitespace-nowrap px-3 py-2.5">{x.loai ? <span className="rounded px-1.5 py-0.5 text-[11px] font-semibold" style={{ backgroundColor: `${mauLoai(x.loai, ht.dsLoai)}1f`, color: mauLoai(x.loai, ht.dsLoai) }}>{bieu(x.loai)} {x.loai}</span> : '—'}</td>
              <td className="whitespace-nowrap px-3 py-2.5 text-slate-600">{tenKhoi(x)}</td>
              <td className="px-3 py-2.5">{x.buoc && <span className={clsx('whitespace-nowrap rounded-full px-1.5 py-0.5 text-[11px] font-medium', MAU_TT[x.buoc_loai])}>{x.buoc}</span>}</td>
              <td className="px-3 py-2.5 text-slate-700">{x.phu_trach || '—'}</td>
              <td className="px-3 py-2.5 text-slate-700">{x.nguoi_tao || '—'}</td>
              <td className="px-3 py-2.5">{x.khach ? <><span className="block">{x.khach.ten}</span>{x.khach.sdt && <a href={`tel:${x.khach.sdt}`} className="so text-[11.5px] text-slate-500 hover:text-accent-700">{x.khach.sdt}</a>}</> : '—'}</td>
              <td className="max-w-[200px] px-3 py-2.5 text-slate-600"><span className="line-clamp-2">{x.dia_diem || x.khach?.dia_chi || '—'}</span></td>
              <td className="whitespace-nowrap px-3 py-2.5 text-right">
                {!ketThuc(x) && ht.hoanThanh && x.duoc_sua && <button type="button" onClick={() => ht.hoanThanh(x)} className="rounded p-1 text-emerald-600 hover:bg-emerald-50" title="Hoàn thành" aria-label={`Hoàn thành: ${x.tieu_de}`}><CheckCircle2 className="size-4" /></button>}
                {x.duoc_sua && <button type="button" onClick={() => ht.sua(x)} className="rounded p-1 text-slate-400 hover:text-accent-600" title="Sửa" aria-label={`Sửa: ${x.tieu_de}`}><Edit3 className="size-4" /></button>}
                {!ketThuc(x) && ht.huy && x.duoc_sua && <button type="button" onClick={() => ht.huy(x)} className="rounded p-1 text-slate-400 hover:text-amber-600" title="Hủy" aria-label={`Huỷ: ${x.tieu_de}`}><Ban className="size-4" /></button>}
                {x.duoc_sua && <button type="button" onClick={() => ht.xoa(x)} className="rounded p-1 text-slate-400 hover:text-red-500" title="Xóa" aria-label={`Xoá: ${x.tieu_de}`}><Trash2 className="size-4" /></button>}
              </td>
            </tr>))}
        </tbody>
      </table>
    </div>
  );
}

function theoNhanVien(ds) {
  // đã tạo / được giao / tổng = số sự kiện khác nhau người đó tạo hoặc phụ trách
  const m = new Map();
  for (const x of ds) {
    for (const [id, ten, k] of [[x.nguoi_tao_id, x.nguoi_tao, 'tao'], [x.phu_trach_id, x.phu_trach, 'giao']]) {
      if (!id) continue;
      const r = m.get(id) || { id, ten, tao: 0, giao: 0, tong: 0 };
      r[k] += 1; m.set(id, r);
    }
  }
  for (const r of m.values()) r.tong = ds.filter((x) => x.nguoi_tao_id === r.id || x.phu_trach_id === r.id).length;
  return [...m.values()].sort((a, b) => b.tong - a.tong);
}

/** Báo cáo tháng như QLCV1 MonthlyStaffReport: thẻ tổng + bảng theo nhân viên (đã tạo / được giao / tổng). */
function BaoCaoThang({ ds, thang, doiThang }) {
  const xong = ds.filter((x) => x.buoc_loai === 'thang').length;
  const nv = theoNhanVien(ds); const max = Math.max(1, ...nv.map((r) => r.tong));
  const the = (t, so, phu, mau) => (
    <div className={clsx('rounded-xl border p-3', mau)}><div className="text-[11px] font-semibold uppercase tracking-wide opacity-80">{t}</div>
      <div className="so mt-1 text-2xl font-bold">{so}</div>{phu && <div className="mt-0.5 text-[10.5px] opacity-70">{phu}</div>}</div>);
  return (
    <div className="space-y-4">
      <div className="flex items-center gap-1.5">
        <button type="button" onClick={() => doiThang(new Date(thang.getFullYear(), thang.getMonth() - 1, 1))} className="nut nut-phu !h-9 !px-2.5" aria-label="Tháng trước"><ChevronLeft className="size-4" /></button>
        <h2 className="so px-2 text-[16px] font-bold">Báo cáo tháng {String(thang.getMonth() + 1).padStart(2, '0')}/{thang.getFullYear()}</h2>
        <button type="button" onClick={() => doiThang(new Date(thang.getFullYear(), thang.getMonth() + 1, 1))} className="nut nut-phu !h-9 !px-2.5" aria-label="Tháng sau"><ChevronRight className="size-4" /></button>
      </div>
      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        {the('Tổng sự kiện', ds.length, null, 'border-blue-200 bg-blue-50 text-blue-900')}
        {the('Nhân viên', nv.length, null, 'border-violet-200 bg-violet-50 text-violet-900')}
        {the('Hoàn thành', xong, `${ds.length ? Math.round((xong / ds.length) * 100) : 0}% tỷ lệ`, 'border-emerald-200 bg-emerald-50 text-emerald-900')}
        {the('Đang chờ', ds.filter((x) => !ketThuc(x)).length, 'Chưa hoàn thành / huỷ', 'border-amber-200 bg-amber-50 text-amber-900')}
      </div>
      {!nv.length ? <Trong /> : (
        <div className="overflow-x-auto rounded-xl border border-slate-200 bg-white">
          <table className="w-full min-w-[560px] text-[13px]">
            <thead><tr className="border-b bg-slate-50/60 text-[11px] uppercase tracking-wide text-slate-500">
              <th className="w-12 px-3 py-2.5 text-left">#</th><th className="px-3 text-left">Nhân viên</th><th className="min-w-[140px] px-3 text-left">Tỷ lệ</th>
              <th className="px-3 text-right" title="Số sự kiện do NV tạo">Đã tạo</th><th className="px-3 text-right" title="Số sự kiện NV được giao phụ trách">Được giao</th><th className="px-3 text-right">Tổng</th></tr></thead>
            <tbody>{nv.map((r, i) => (
              <tr key={r.id} className="border-b border-slate-100 hover:bg-slate-50/70">
                <td className="so px-3 py-2.5 text-slate-400">{i + 1}</td>
                <td className="px-3 py-2.5"><span className="flex items-center gap-2"><ChuCai chu={(r.ten || '?').charAt(0)} /><span className="truncate font-medium">{r.ten}</span></span></td>
                <td className="px-3 py-2.5"><div className="h-2 max-w-[180px] overflow-hidden rounded-full bg-slate-100"><div className="h-full rounded-full bg-accent-500" style={{ width: `${Math.round((r.tong / max) * 100)}%` }} /></div></td>
                <td className="so px-3 py-2.5 text-right text-blue-700">{r.tao}</td><td className="so px-3 py-2.5 text-right text-violet-700">{r.giao}</td>
                <td className="so px-3 py-2.5 text-right font-bold">{r.tong}</td></tr>))}</tbody>
          </table>
        </div>)}
    </div>
  );
}

/** Loại sự kiện = lựa chọn của trường "Loại sự kiện" (như tab Loại QLCV1). Lưu gửi lại đủ mọi trường của module (luu_module_truong thay cả danh sách). */
function QuanLyLoai({ module, truong, ds }) {
  const tl = truong.find((t) => t.kieu === 'chon_mot');
  const [dsLoai, setDsLoai] = useState(null);
  const [moi, setMoi] = useState('');
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { if (tl) setDsLoai(tl.lua_chon || []); }, [tl]);
  if (!tl || !dsLoai) return <div className="h-40 animate-pulse rounded-xl bg-slate-100" />;
  const doi = JSON.stringify(dsLoai) !== JSON.stringify(tl.lua_chon || []);
  async function luu() {
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put('/cai-dat-module/truong', { module_id: module.id, ds: truong.map((t) => ({ id: t.id, ten: t.ten, bat_buoc: !!t.bat_buoc,
        ...(t.lua_chon?.length || t.id === tl.id ? { lua_chon: t.id === tl.id ? dsLoai : t.lua_chon } : {}) })) });
      setTb('Đã lưu loại sự kiện — tải lại trang để thấy ở bộ lọc và hộp tạo.');
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="space-y-3 rounded-xl border border-slate-200 bg-white p-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h2 className="text-[15px] font-semibold">Loại sự kiện <span className="text-[12px] font-normal text-slate-500">(trường "{tl.ten}" của mục {module.ten})</span></h2>
        <button type="button" onClick={luu} disabled={!doi || dang} className="nut nut-chinh !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu loại</button>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      <ul className="divide-y divide-slate-100 rounded-lg border border-slate-100">
        {dsLoai.map((l) => {
          const so = ds.filter((x) => x.loai === l).length;
          return (
            <li key={l} className="flex items-center gap-3 px-3 py-2.5">
              <span className="flex size-8 items-center justify-center rounded-lg text-lg" style={{ backgroundColor: `${mauLoai(l, dsLoai)}1f` }}>{bieu(l)}</span>
              <span className="flex-1 font-medium" style={{ color: mauLoai(l, dsLoai) }}>{l}</span>
              <span className="so text-[12px] text-slate-500">{so} sự kiện đang xem</span>
              <button type="button" onClick={() => setDsLoai((x) => x.filter((y) => y !== l))} className="rounded p-1 text-slate-400 hover:bg-red-50 hover:text-red-600"
                title="Bỏ loại (sự kiện cũ vẫn giữ tên loại)" aria-label={`Bỏ loại ${l}`}><Trash2 className="size-4" /></button>
            </li>);
        })}
      </ul>
      <form onSubmit={(e) => { e.preventDefault(); const t = moi.trim(); if (t && !dsLoai.includes(t)) setDsLoai((x) => [...x, t]); setMoi(''); }} className="flex gap-2">
        <input value={moi} onChange={(e) => setMoi(e.target.value)} maxLength={100} placeholder="Thêm loại: Lấy hàng, Nghiệm thu…" aria-label="Tên loại mới" className="o-nhap !h-9 max-w-sm" />
        <button disabled={!moi.trim()} className="nut nut-phu !h-9"><Plus className="size-4" aria-hidden />Thêm</button>
      </form>
      <p className="text-[12px] text-slate-500">Chỉ quản trị lưu được. Bỏ một loại không đổi các sự kiện đã chọn loại đó.</p>
    </div>
  );
}

function HopLyDo({ tieuDe, moTa, x, nut, toiThieu = 1, dong, gui }) {
  const [ly, setLy] = useState('');
  return (
    <HopThoai tieuDe={tieuDe} moTa={x.tieu_de} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        <button onClick={() => gui(ly.trim())} disabled={ly.trim().length < toiThieu} className="nut nut-huy">{nut}</button></>}>
      <p className="mb-2 text-[12.5px] text-slate-500">{moTa}</p>
      <textarea autoFocus value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} rows={4} placeholder="Nhập lý do (bắt buộc)…" aria-label="Lý do" className="o-nhap !h-auto py-2" />
    </HopThoai>
  );
}

/** Tạo / sửa sự kiện (như EventCreateModal QLCV1): tiêu đề, loại, ngày, giờ bắt đầu — kết thúc, địa điểm, deal, phụ trách, người tham gia, ghi chú. */
function HopSuKien({ module, truong, congTy, nguoiDs, hop, toiId, coTao, dong, xong }) {
  const sua = hop.x;
  const T = useMemo(() => ({ loai: truong.find((t) => t.kieu === 'chon_mot'), gio: truong.find((t) => /^giờ/i.test(t.ten) && !/kết thúc/i.test(t.ten)),
    gio_kt: truong.find((t) => /giờ kết thúc/i.test(t.ten)), dd: truong.find((t) => /^địa điểm/i.test(t.ten)) }), [truong]);
  const [f, setF] = useState(() => (sua
    ? { tieu_de: sua.tieu_de, ngay: sua.ngay, gio: sua.gio || '', gio_kt: sua.gio_ket_thuc || '', loai: sua.loai || '', dia_diem: sua.dia_diem || '', phu_trach_id: sua.phu_trach_id || '', mo_ta: sua.mo_ta || '' }
    : { tieu_de: '', ngay: hop.ngay, gio: '', gio_kt: '', loai: '', dia_diem: '', phu_trach_id: toiId || '', mo_ta: '' }));
  const [thamGia, setThamGia] = useState(() => (sua ? sua.tham_gia.map((n) => n.id) : []));
  const [deal, setDeal] = useState(null);
  const [q, setQ] = useState('');
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.value }));
  useEffect(() => {
    if (sua || deal || !q.trim()) { setKq(null); return undefined; }
    const t = setTimeout(() => api.get('/ban-ghi/tim', { params: { module: 'crm', q } }).then((r) => setKq(r.data.filter((b) => b.cong_ty_id === congTy.id))).catch(() => setKq([])), 250);
    return () => clearTimeout(t);
  }, [q, deal, sua, congTy.id]);
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      const tr = Object.fromEntries([[T.loai?.id, f.loai || null], [T.gio?.id, f.gio || null], [T.gio_kt?.id, f.gio_kt || null], [T.dd?.id, f.dia_diem.trim() || null]]
        .filter(([k, v]) => k && (sua || v)));
      const co = { tieu_de: f.tieu_de.trim(), han_chot: f.ngay, phu_trach_id: f.phu_trach_id || null, mo_ta: f.mo_ta.trim() || null };
      let id = sua?.id;
      if (sua) {
        await api.patch(`/ban-ghi/${id}`, co);
        if (Object.keys(tr).length) await api.put(`/ban-ghi/${id}/truong`, { truong: tr });
      } else {
        const r = deal ? await api.post(`/hanh-trinh/${deal.id}/su-kien`, { ...co, ...(Object.keys(tr).length && { truong: tr }) })
          : await api.post('/ban-ghi', { cong_ty_id: congTy.id, module_id: module.id, ...co, ...(Object.keys(tr).length && { truong: tr }) });
        id = r.data.id;
      }
      const cu = sua ? sua.tham_gia.map((n) => n.id) : [];
      const them = thamGia.filter((x) => !cu.includes(x) && x !== co.phu_trach_id); const bo = cu.filter((x) => !thamGia.includes(x));
      if (them.length || bo.length) await api.put(`/ban-ghi/${id}/thanh-vien`, { them: them.map((x) => ({ nhan_vien_id: x, vai: 'tham_gia' })), bo });
      xong(sua ? `Đã lưu "${co.tieu_de}".` : `Đã tạo sự kiện "${co.tieu_de}".`);
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={sua ? 'Sửa sự kiện' : 'Tạo sự kiện'} moTa={sua ? sua.tieu_de : 'Khảo sát, lắp đặt, bàn giao, bảo hành, gặp khách… Gắn deal để thấy khách, SĐT, sale ngay trên lịch.'} dong={dong} rong="max-w-2xl"
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button form="hop-su-kien" disabled={dang || !f.tieu_de.trim() || !f.ngay || (!sua && !coTao)} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{sua ? 'Lưu' : 'Tạo sự kiện'}</button></>}>
      <form id="hop-su-kien" onSubmit={gui} className="space-y-3">
        {!sua && !coTao && <BaoLoi>Vai trò của bạn chưa có quyền «Tạo» ở mục {module.ten}. Nhờ quản trị cấp ở Hệ thống → Phân quyền & Vai trò.</BaoLoi>}
        <BaoLoi>{loi}</BaoLoi>
        <label className="block"><span className="nhan-truong">Tiêu đề *</span>
          <input autoFocus value={f.tieu_de} onChange={dat('tieu_de')} maxLength={300} placeholder="Vd: Lắp tủ bếp nhà chị Lan" className="o-nhap" /></label>
        {T.loai && (
          <div><span className="nhan-truong">{T.loai.ten}</span>
            <div className="flex flex-wrap gap-1.5">
              {(T.loai.lua_chon || []).map((l) => (
                <button key={l} type="button" onClick={() => setF((x) => ({ ...x, loai: x.loai === l ? '' : l }))} aria-pressed={f.loai === l}
                  className={clsx('h-8 rounded-full border px-3 text-[12.5px] font-semibold transition', f.loai === l ? 'border-transparent text-white' : 'border-slate-200 bg-white text-slate-700 hover:border-slate-300')}
                  style={f.loai === l ? { backgroundColor: mauLoai(l, T.loai.lua_chon) } : undefined}>{bieu(l)} {l}</button>))}
            </div></div>)}
        <div className="grid gap-3 sm:grid-cols-3">
          <label className="block"><span className="nhan-truong">Ngày *</span><ONgay value={f.ngay} onChange={dat('ngay')} className="o-nhap" /></label>
          {T.gio && <label className="block"><span className="nhan-truong">Giờ bắt đầu</span><input type="time" value={f.gio} onChange={dat('gio')} className="o-nhap" /></label>}
          {T.gio_kt && <label className="block"><span className="nhan-truong">Giờ kết thúc</span><input type="time" value={f.gio_kt} min={f.gio || undefined} onChange={dat('gio_kt')} className="o-nhap" /></label>}
        </div>
        {T.dd && <label className="block"><span className="nhan-truong">Địa điểm</span>
          <input value={f.dia_diem} onChange={dat('dia_diem')} maxLength={1000} placeholder={deal ? 'Bỏ trống = địa chỉ khách của deal' : 'Địa chỉ'} className="o-nhap" /></label>}
        {!sua && (
          <div><span className="nhan-truong">Deal (không bắt buộc)</span>
            {deal ? (
              <div className="flex items-center gap-2 rounded-lg border border-accent-200 bg-accent-50 px-3 py-2 text-[13px]">
                <span className="so text-slate-500">#{deal.so}</span><span className="min-w-0 flex-1 truncate font-semibold">{deal.tieu_de}</span>
                <button type="button" onClick={() => { setDeal(null); setQ(''); }} className="rounded p-1 text-slate-500 hover:bg-white" aria-label="Bỏ deal"><X className="size-4" /></button></div>
            ) : (<>
              <label className="relative block"><Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
                <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tìm deal theo tên khách, SĐT, #số" aria-label="Tìm deal" className="o-nhap pl-9" /></label>
              {kq && <ul className="mt-1 max-h-40 divide-y divide-slate-100 overflow-y-auto rounded-lg border border-slate-200">
                {kq.map((b) => <li key={b.id}><button type="button" onClick={() => { setDeal(b); setF((x) => ({ ...x, tieu_de: x.tieu_de || b.tieu_de })); }} className="flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50">
                  <span className="so text-slate-500">#{b.so}</span><span className="min-w-0 flex-1 truncate font-medium">{b.tieu_de}</span></button></li>)}
                {!kq.length && <li className="px-3 py-2 text-[13px] text-slate-500">Không tìm thấy deal ở công ty này.</li>}</ul>}
            </>)}</div>)}
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Phụ trách</span>
            <select value={f.phu_trach_id} onChange={dat('phu_trach_id')} className="o-nhap"><option value="">— Chưa giao —</option>
              {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Thêm người tham gia</span>
            <select value="" onChange={(e) => e.target.value && setThamGia((x) => [...x, e.target.value])} className="o-nhap">
              <option value="">+ Chọn người…</option>{nguoiDs.filter((n) => !thamGia.includes(n.id) && n.id !== f.phu_trach_id).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
        </div>
        {thamGia.length > 0 && <div className="flex flex-wrap gap-1.5">{thamGia.map((id) => (
          <span key={id} className="flex h-7 items-center gap-1 rounded-full border border-slate-200 bg-white pl-2.5 pr-1 text-[12.5px]">{nguoiDs.find((n) => n.id === id)?.ho_ten || '…'}
            <button type="button" onClick={() => setThamGia((x) => x.filter((y) => y !== id))} className="rounded-full p-0.5 text-slate-500 hover:text-rose-600" aria-label="Bỏ người tham gia"><X className="size-3.5" /></button></span>))}</div>}
        <label className="block"><span className="nhan-truong">Mô tả / ghi chú</span>
          <textarea value={f.mo_ta} onChange={dat('mo_ta')} maxLength={5000} rows={3} className="o-nhap !h-auto py-2" /></label>
      </form>
    </HopThoai>
  );
}
