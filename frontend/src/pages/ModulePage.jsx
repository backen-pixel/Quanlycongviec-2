import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useLocation, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarClock, CalendarDays, ChevronDown, ChevronUp, Columns3, Download, Eye, EyeOff, LayoutDashboard, List, Loader2, Plus, Search, Share2, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { chuCaiDau, gioCuaLuc, homNay, ngayCuaLuc, ngayVN } from '../lib/dinhDang';
import { chuHanThe, MAU, NHOM_HAN, nhomHan, PIPELINE, tien, tienGon, UU_TIEN, useModules } from '../lib/module';
import { BaoLoi, ChuCai, Nhan } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import { cheHienTai } from '../lib/phanHe';
import Kanban, { NguonLead, NutGhim, tachSdt, TheBanGhi } from '../components/module/Kanban';
import { TH } from '../components/module/Khoi';
import ChiTietBanGhi from '../components/module/ChiTietBanGhi';
import HopDatHan from '../components/module/HopDatHan';
import { HopBanGiaoLD, HopBanGiaoSX, HopGhiDeCong, LOI_BAN_GIAO, LOI_BAN_GIAO_LD, LOI_CONG } from '../components/module/khoi/KhoiSanXuat';
import { HopNghiemThu, LOI_NGHIEM_THU } from '../components/module/khoi/KhoiLapDat';
import LichThang from '../components/module/LichThang';
import { useCongTyChon } from '../layouts/AppLayout';
import TongQuan from '../components/module/TongQuan';
import TongQuanXuong from '../components/module/TongQuanXuong';
import ThanhHangLoat from '../components/module/ThanhHangLoat';
import { useHoiLyDo } from '../components/module/HopLyDo';
import { useHoiThang } from '../components/module/HopThangDeal';
import { canLyDoLui, laThangDeal } from '../lib/thangDeal';
import ONgay from '../components/ONgay';
import { OTruong, useTruong } from '../components/module/KhoiTruong';
import { KENH } from '../components/mxh/kenh';
import { ymd } from '../lib/lich';
import { taiCsv } from '../lib/csv';
import { khopTim, tachTim } from '../lib/timThe';
import { useBangRealtime } from '../lib/bangRealtime';

const KIEU = [['overview', 'Tổng quan', LayoutDashboard], ['kanban', 'Kanban', Columns3], ['list', 'Danh sách', List], ['activity', 'Hoạt động', CalendarClock], ['lich', 'Lịch', CalendarDays]];
const LOC = [['tat_ca', 'Đang mở'], ['cua_toi', 'Của tôi'], ['qua_han', 'Quá hạn'], ['hom_nay', 'Đến hạn hôm nay'], ['khong_han', 'Chưa có hạn'],
  ['chua_giao', 'Chưa giao'], ['ket_thuc', 'Đã kết thúc']];
// điều kiện của từng bộ lọc trên bản ghi đang mở (tat_ca / ket_thuc xử lý riêng)
const DIEU_KIEN = { cua_toi: (b, toi) => b.phu_trach_id === toi, chua_giao: (b) => !b.phu_trach_id,
  qua_han: (b) => nhomHan(b.han_chot, b.han_gio) === 'qua_han', hom_nay: (b) => nhomHan(b.han_chot, b.han_gio) === 'hom_nay', khong_han: (b) => !b.han_chot };
// Bộ lọc trong hộp: khu vực, phụ trách, SĐT, giai đoạn, ưu tiên + dữ liệu Marketing (050) — kênh, Trang / OA, khách đang chờ, ngày tạo
const MK0 = { khu_vuc: '', nguoi: '', sdt: '', buoc: '', uu_tien: '', nhan: '', kenh: '', trang: '', chua_doc: false, ky: '', tu: '', den: '' };
// Bộ lọc chia tab (docs/05 HopLoc): mỗi tab gom các chip của nó để đếm số lọc đang bật
const NHOM_GD = { lead: ['Lead', 'bg-sky-50 text-sky-700'], deal: ['Deal', 'bg-violet-50 text-violet-700'], khach: ['Khách', 'bg-emerald-50 text-emerald-700'] };

/** Ô tìm có gợi ý (combobox): gõ là hiện tối đa 8 thẻ khớp trên mọi Lead / Deal / Khách (không theo bộ lọc) — bấm hoặc ↑↓ + Enter để mở thẻ,
 *  Esc đóng. Bảng bên dưới vẫn lọc theo ô tìm như cũ. Khớp dùng lib/timThe (tên, SĐT, #số, phụ trách… không dấu). */
function OTimGoiY({ tim, setTim, ds, tenBuoc, onMo }) {
  const [mo, setMo] = useState(false);
  const [chon, setChon] = useState(0);
  const goiY = useMemo(() => {
    const tu = tachTim(tim);
    if (!tu.length || !ds) return [];
    const ma = tim.trim().replace(/^#/, '');
    return ds.filter((b) => khopTim(b, tu, tenBuoc[b.buoc_id]?.ten))
      // đúng mã lên đầu, rồi thẻ đang mở, rồi mới cập nhật
      .sort((a, b) => (String(b.so) === ma) - (String(a.so) === ma) || !!a.ket_thuc_luc - !!b.ket_thuc_luc
        || String(b.cap_nhat_luc || '').localeCompare(String(a.cap_nhat_luc || '')));
  }, [tim, ds, tenBuoc]);
  useEffect(() => { setChon(0); }, [tim]);
  const hien = mo && tim.trim() && ds;
  const moThe = (b) => { setMo(false); onMo(b.id); };
  const phim = (e) => {
    if (!hien) return;
    if (e.key === 'ArrowDown') { e.preventDefault(); setChon((i) => Math.min(i + 1, Math.min(goiY.length, 8) - 1)); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setChon((i) => Math.max(i - 1, 0)); }
    else if (e.key === 'Enter' && goiY[chon]) { e.preventDefault(); moThe(goiY[chon]); }
    else if (e.key === 'Escape') { e.stopPropagation(); setMo(false); }
  };
  return (
    <div className="relative min-w-[200px] flex-1 sm:max-w-md" onBlur={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) setMo(false); }}>
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input type="search" value={tim} onChange={(e) => { setTim(e.target.value); setMo(true); }} onFocus={() => setMo(true)} onKeyDown={phim}
        placeholder="Tìm tên khách, SĐT, mã #số, tên thẻ, người phụ trách…" title="Gõ nhiều từ để thu hẹp, vd: lan 0903 — không cần dấu"
        aria-label="Tìm bản ghi" role="combobox" aria-expanded={!!hien} aria-controls="goi-y-tim" aria-autocomplete="list"
        aria-activedescendant={hien && goiY[chon] ? `goi-y-${goiY[chon].id}` : undefined} className="o-nhap !h-10 pl-9 text-[13px]" />
      {hien && (
        <div className="absolute left-0 right-0 top-full z-30 mt-1.5 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-xl shadow-slate-900/10">
          {!goiY.length ? <p className="px-4 py-3 text-[13px] text-slate-500">Không có thẻ nào khớp "{tim.trim()}".</p> : (
            <ul id="goi-y-tim" role="listbox" aria-label="Gợi ý thẻ" className="max-h-96 overflow-y-auto py-1">
              {goiY.slice(0, 8).map((b, i) => {
                const gd = tenBuoc[b.buoc_id]; const nhom = NHOM_GD[gd?.nhom];
                return (
                  <li key={b.id} id={`goi-y-${b.id}`} role="option" aria-selected={i === chon}>
                    <button type="button" tabIndex={-1} onMouseEnter={() => setChon(i)} onMouseDown={(e) => e.preventDefault()} onClick={() => moThe(b)}
                      className={clsx('flex w-full items-start gap-3 px-3 py-2 text-left', i === chon ? 'bg-accent-50' : 'hover:bg-slate-50')}>
                      <span className="so mt-0.5 w-11 shrink-0 text-[12px] font-semibold text-slate-400">#{b.so}</span>
                      <span className="min-w-0 flex-1">
                        <span className={clsx('block truncate text-[13.5px] font-semibold', b.ket_thuc_luc ? 'text-slate-500' : 'text-slate-900')}>{b.tieu_de}</span>
                        <span className="block truncate text-[12px] text-slate-500">
                          {[b.khach_ten && !b.tieu_de.includes(b.khach_ten) && b.khach_ten, b.khach_sdt && !so_(b.tieu_de).includes(so_(b.khach_sdt)) && b.khach_sdt,
                            b.phu_trach ? `PT: ${b.phu_trach}` : 'Chưa giao'].filter(Boolean).join(' · ')}</span>
                      </span>
                      <span className="flex shrink-0 flex-col items-end gap-1">
                        {nhom && <span className={clsx('rounded px-1.5 py-0.5 text-[10.5px] font-bold uppercase', nhom[1])}>{nhom[0]}</span>}
                        {gd && <span className="max-w-[9rem] truncate text-[11px] text-slate-500">{gd.ten}</span>}
                      </span>
                    </button>
                  </li>);
              })}
            </ul>)}
          {goiY.length > 0 && <p className="border-t border-slate-100 bg-slate-50 px-3 py-1.5 text-[11px] text-slate-500">
            {goiY.length > 8 ? `${goiY.length} thẻ khớp — hiện 8 thẻ đầu · ` : `${goiY.length} thẻ khớp · `}↑↓ chọn · Enter mở · Esc đóng</p>}
        </div>)}
    </div>
  );
}

const TAB_LOC = [['pham_vi', 'Phạm vi', ['khu_vuc', 'nguoi']], ['trang_thai', 'Trạng thái', ['trang_thai']],
  ['the', 'Thẻ', ['buoc', 'uu_tien', 'nhan', 'sdt']], ['nguon', 'Nguồn', ['kenh', 'trang', 'chua_doc']], ['thoi_gian', 'Ngày tạo', ['ky']]];
const KY = [['', 'Tất cả'], ['hom_nay', 'Hôm nay'], ['tuan', 'Tuần này'], ['thang', 'Tháng này'], ['tuy', 'Tuỳ chỉnh']];
const so_ = (t) => (t || '').replace(/\D/g, '');
const tenKenh = (k) => (k === 'khong' ? 'Không qua kênh' : KENH[k]?.ten || k);
/** Khoảng ngày tạo của bộ lọc kỳ, theo giờ máy (như mọi ngày hiển thị). */
function khoangKy({ ky, tu, den }) {
  const d = new Date();
  if (ky === 'tuy') return [tu || null, den || null];
  if (ky === 'hom_nay') return [ymd(d), ymd(d)];
  if (ky === 'tuan') { const t = new Date(d); t.setDate(d.getDate() - ((d.getDay() + 6) % 7)); return [ymd(t), null]; }
  if (ky === 'thang') return [ymd(new Date(d.getFullYear(), d.getMonth(), 1)), null];
  return [null, null];
}
const nhanKy = (mk) => (mk.ky === 'tuy'
  ? `Tạo ${mk.tu ? ngayVN(mk.tu) : '…'} – ${mk.den ? ngayVN(mk.den) : '…'}`
  : `Tạo ${KY.find(([k]) => k === mk.ky)[1].toLowerCase()}`);
const ghi = (k, v) => { try { localStorage.setItem(k, v); } catch { /* chế độ riêng tư */ } };

/** Dải số liệu trên Kanban / Danh sách / Hoạt động: mỗi ô nhãn + số + ghi chú; ô có `bam` thì bấm để lọc nhanh. Thu gọn còn một dòng. */
function DaiSoLieu({ o, gon, doiGon }) {
  if (gon) return (
    <div className="the mb-4 flex items-center gap-x-4 gap-y-1 overflow-x-auto px-4 py-2.5 text-[13px] text-slate-500">
      {o.map((x) => <span key={x.nhan} className="shrink-0 whitespace-nowrap">{x.nhan} <b className={clsx('so text-slate-900', x.mau)}>{x.so}</b></span>)}
      <button type="button" onClick={doiGon} className="ml-auto flex shrink-0 items-center gap-1 text-[12px] font-semibold text-slate-500 hover:text-accent-700" aria-expanded={false}>
        Mở rộng<ChevronDown className="size-3.5" aria-hidden /></button>
    </div>
  );
  return (
    <section className="the relative mb-4 px-2 py-3 xl:pr-24" aria-label="Số liệu các thẻ đang lọc">
      <button type="button" onClick={doiGon} className="absolute right-3 top-2 flex items-center gap-1 text-[12px] font-semibold text-slate-400 hover:text-accent-700" aria-expanded>
        Thu gọn<ChevronUp className="size-3.5" aria-hidden /></button>
      <div className="grid grid-cols-2 sm:grid-cols-3 xl:flex xl:divide-x xl:divide-slate-100">
        {o.map((x) => {
          const Vo = x.bam ? 'button' : 'div';
          return (
            <Vo key={x.nhan} {...(x.bam && { type: 'button', onClick: x.bam, title: `Lọc: ${x.nhan.toLowerCase()}` })}
              className={clsx('min-w-0 flex-1 rounded-lg px-4 py-2 text-left', x.bam && 'transition hover:bg-slate-50')}>
              <p className="nhan-nho truncate pr-14 xl:pr-0">{x.nhan}</p>
              <p className={clsx('so mt-1.5 truncate text-[22px] font-bold leading-7 text-slate-900', x.mau)} title={x.tieuDe}>{x.so}</p>
              <p className={clsx('mt-1 truncate text-[12px] text-slate-500', x.mauGhi)}>{x.ghiChu}</p>
            </Vo>
          );
        })}
      </div>
    </section>
  );
}

// SĐT so bằng chữ số, +84 / 84 đầu đổi về 0
const chuanSdt = (t) => so_(t).replace(/^84(?=\d{9}$)/, '0');

/** Hộp tạo thẻ. `dsMo` = thẻ đang tải (đã theo quyền xem của người dùng) để báo trùng SĐT với thẻ còn mở.
 * `khach` ({id, ten}): mở từ hồ sơ khách ("Tạo thẻ cho khách này") — tạo xong gắn khách vào thẻ. */
function TaoMoi({ module, congTyId, nguoiDs, toiId, coTien, khach, dong, xong, dsMo, tenBuoc, moThe }) {
  const [f, setF] = useState({ tieu_de: khach?.ten || '', sdt: '', phu_trach_id: toiId, han_chot: '', uu_tien: 'thuong', gia_tri: '', mo_ta: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const batBuoc = useTruong(module.id).filter((t) => t.bat_buoc);   // 075: chỉ hỏi trường bắt buộc, trường khác điền trong chi tiết
  const [truong, setTruong] = useState({});
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const sdt = chuanSdt(f.sdt);
  const trung = sdt.length < 9 ? [] : (dsMo || []).filter((b) => !b.ket_thuc_luc
    && [b.khach_sdt, tachSdt(b.tieu_de).sdt].some((x) => x && chuanSdt(x) === sdt)).slice(0, 3);
  async function gui(e) {
    e.preventDefault(); setDang(true); setLoi('');
    // SĐT theo quy ước tiêu đề lead "Tên — SĐT" (tachSdt đọc lại), trừ khi tiêu đề đã có số đó
    const tieuDe = f.sdt.trim() && !so_(f.tieu_de).includes(so_(f.sdt)) ? `${f.tieu_de.trim()} — ${f.sdt.trim()}` : f.tieu_de;
    try {
      const r = await api.post('/ban-ghi', { cong_ty_id: congTyId, module_id: module.id, tieu_de: tieuDe, uu_tien: f.uu_tien,
        phu_trach_id: f.phu_trach_id || null, han_chot: f.han_chot || null, mo_ta: f.mo_ta.trim() || null,
        ...(coTien && f.gia_tri !== '' && { gia_tri: Number(f.gia_tri) }),
        ...(batBuoc.length > 0 && { truong: Object.fromEntries(Object.entries(truong).filter(([, v]) => v != null)) }) });
      if (khach) {
        await api.put('/khach-hang/gan', { ban_ghi_id: r.data.id, doi_tac_id: khach.id })
          .catch((er) => window.alert(`Đã tạo thẻ nhưng chưa gắn được khách: ${loiCua(er)}. Gắn lại trong khối Khách hàng của thẻ.`));
      }
      xong(r.data.id);
    } catch (err) { setLoi(loiCua(err)); setDang(false); }
  }
  return (
    <div className="fixed inset-0 z-40 flex items-start justify-center overflow-y-auto p-4 pt-[8vh]" role="dialog" aria-modal="true" aria-label={`Tạo mới ${module.ten}`}>
      <div className="hien-mo absolute inset-0 bg-navy-900/40 backdrop-blur-[2px]" onClick={dong} />
      <form onSubmit={gui} className="the hop-vao relative w-full max-w-lg space-y-4 p-6">
        <div className="flex items-center"><h2 className="flex-1 text-lg font-bold">Tạo mới · {module.ten}{khach && <span className="block text-[13px] font-normal text-slate-500">Cho khách: {khach.ten}</span>}</h2>
          <button type="button" onClick={dong} className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label="Đóng"><X className="size-5" /></button></div>
        <label className="block"><span className="nhan-truong">Tiêu đề *</span><input autoFocus required maxLength={300} value={f.tieu_de} onChange={doi('tieu_de')} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">SĐT khách</span>
          <input type="tel" inputMode="tel" maxLength={20} value={f.sdt} onChange={doi('sdt')} placeholder="vd 0903 948 706" className="o-nhap so" /></label>
        {trung.length > 0 && (
          <div role="status" className="space-y-1.5 rounded-lg border border-amber-200 bg-amber-50 px-3 py-2.5 text-[13px] text-amber-900">
            {trung.map((b) => (
              <p key={b.id} className="flex items-center gap-2">
                <span className="min-w-0 flex-1">Khách này đang có thẻ <b className="so">#{b.so}</b> ({tenBuoc[b.buoc_id]?.ten || '—'}, {b.phu_trach || 'chưa giao'})</span>
                <button type="button" onClick={() => moThe(b.id)} className="shrink-0 font-semibold text-accent-700 hover:underline">Mở thẻ</button></p>))}
            <p className="text-[12px] text-amber-700">Vẫn tạo thẻ mới được nếu đây là nhu cầu khác.</p>
          </div>)}
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block sm:col-span-2"><span className="nhan-truong">Người phụ trách</span>
            <select value={f.phu_trach_id} onChange={doi('phu_trach_id')} className="o-nhap"><option value="">— Chưa giao —</option>
              {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}{n.id === toiId ? ' (tôi)' : ''}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Hạn chót</span><ONgay value={f.han_chot} onChange={doi('han_chot')} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Ưu tiên</span>
            <select value={f.uu_tien} onChange={doi('uu_tien')} className="o-nhap">{Object.entries(UU_TIEN).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}</select></label>
          {coTien && <label className="block sm:col-span-2"><span className="nhan-truong">Giá trị (đ)</span><input type="number" min="0" step="1000" value={f.gia_tri} onChange={doi('gia_tri')} className="o-nhap so" /></label>}
        </div>
        {batBuoc.length > 0 && <div className="grid gap-3 sm:grid-cols-2">{batBuoc.map((t) => (
          <div key={t.id} className={clsx((t.kieu === 'chu' || t.kieu === 'chon_nhieu') && 'sm:col-span-2')}><span className="nhan-truong">{t.ten} *</span>
            <OTruong f={t} value={truong[t.id]} onDoi={(v) => setTruong((x) => ({ ...x, [t.id]: v }))} /></div>))}</div>}
        <label className="block"><span className="nhan-truong">Mô tả</span><textarea rows={3} maxLength={5000} value={f.mo_ta} onChange={doi('mo_ta')} className="o-nhap !h-auto py-2" /></label>
        <BaoLoi>{loi}</BaoLoi>
        <div className="flex justify-end gap-2"><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button disabled={dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}Tạo</button></div>
      </form>
    </div>
  );
}

export default function ModulePage() {
  const { ma } = useParams();
  const [tham, setTham] = useSearchParams();
  const { toi, congTy, coQuyen, chonCongTy } = useAuth();
  const toiId = toi.nhan_vien.id;
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const [ds, setDs] = useState(null);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [loi, setLoi] = useState('');
  const che = cheHienTai(ma, tham.toString());
  const [loc, setLoc] = useState('tat_ca');
  const [mk, setMk] = useState(MK0);
  const [tim, setTim] = useState('');
  const [tabLoc_, setTabLoc] = useState('pham_vi');
  const [tao, setTao] = useState(false);          // true | { id, ten } khách (mở từ hồ sơ khách, router state taoChoKhach)
  const viTri = useLocation();
  const diToi = useNavigate();
  const [chon, setChon] = useState([]);          // id bản ghi đang chọn ở Danh sách (thao tác hàng loạt)
  const [tbLoat, setTbLoat] = useState('');        // kết quả thao tác hàng loạt (120)
  const mo = tham.get('record');
  // ?company=<id>: mở thẻ của công ty khác (vd lead đã chuyển sang CRM công ty sở hữu) → đổi công ty đang chọn trước, nếu được vào
  const ctMuon = tham.get('company');
  const doiCt = Boolean(ctMuon && ctMuon !== congTy?.id && toi.cong_ty.some((c) => c.id === ctMuon));
  useEffect(() => {
    if (!ctMuon) return;
    if (doiCt) chonCongTy(ctMuon);
    // bỏ ?company= khỏi URL sau khi đổi, kẻo lần đổi công ty sau bị kéo về
    setTham((t) => { const x = new URLSearchParams(t); x.delete('company'); return x; }, { replace: true });
  }, [doiCt, ctMuon, chonCongTy, setTham]);
  const moBg = useCallback((id) => setTham((t) => { const x = new URLSearchParams(t); if (id) x.set('record', id); else x.delete('record'); return x; }), [setTham]);

  // 195: mặc định không tải thẻ đã kết thúc (trừ tab Khách và thẻ kết thúc tháng này — dải số liệu cần); soAn = số thẻ bỏ ra.
  // Chọn "Đã kết thúc" mới tải đủ.
  const xemDong = loc === 'ket_thuc';
  const [soAn, setSoAn] = useState(0);
  const tai = useCallback(() => {
    if (!module || !congTy) return;
    api.get('/ban-ghi', { params: { cong_ty_id: congTy.id, module_id: module.id, ...(!xemDong && { chi_mo: '1' }) } })
      .then((r) => { setDs(r.data.ds ?? r.data); setSoAn(r.data.so_an || 0); setCapNhat(gioCuaLuc(new Date())); })
      .catch((e) => setLoi(loiCua(e)));
  }, [module, congTy, xemDong]);
  const [capNhat, setCapNhat] = useState('');
  useEffect(() => { setDs(null); setLoi(''); tai(); }, [tai]);
  // 283: người khác đổi thẻ → tự tải lại; ai đang kéo / đang xem thẻ nào
  const [keoId, setKeoId] = useState(null);
  const khac = useBangRealtime({ congTyId: congTy?.id, moduleId: module?.id, ten: toi.nhan_vien.ho_ten, xem: mo, keo: keoId, taiLai: tai });
  useEffect(() => { if (congTy) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy]);
  // khu vực của công ty: cho bộ lọc, và tên trên thẻ (công ty chỉ một khu vực thì thẻ không ghi — thừa)
  const [khuVucDs, setKhuVucDs] = useState([]);
  useEffect(() => {
    setKhuVucDs([]);
    if (congTy) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: congTy.id } }).then((r) => setKhuVucDs(r.data)).catch(() => {});
  }, [congTy]);
  const khuVuc = useMemo(() => (khuVucDs.length > 1 ? Object.fromEntries(khuVucDs.map((k) => [k.id, k.ten])) : null), [khuVucDs]);
  const dsCongTy = useCongTyChon();
  useEffect(() => { setLoc('tat_ca'); setMk(MK0); setTim(''); }, [ma]);
  useEffect(() => { setMk((m) => ({ ...m, khu_vuc: '', nguoi: '' })); }, [congTy?.id]);   // khu vực, người thuộc công ty cũ
  useEffect(() => { setChon([]); setTbLoat(''); }, [ma, loc, mk, tim, che, congTy?.id]);   // đổi công ty: bỏ chọn (không thao tác nhầm thẻ công ty cũ)

  const homnay = homNay();
  const dem = useMemo(() => {
    const x = ds || [];
    const mo_ = x.filter((b) => !b.ket_thuc_luc);
    const d = { tat_ca: mo_.length, ket_thuc: x.length - mo_.length + soAn };
    for (const [k, f] of Object.entries(DIEU_KIEN)) d[k] = mo_.filter((b) => f(b, toiId)).length;
    d.chua_doc = mo_.filter((b) => b.tin_chua_doc > 0).length;
    return d;
  }, [ds, soAn, toiId, homnay]);
  // Trang / OA có trong dữ liệu; module không có lead từ kênh thì ẩn hẳn phần lọc marketing
  const trangDs = useMemo(() => [...new Set((ds || []).flatMap((b) => b.trang || []))].sort(), [ds]);
  const nhanDs = useMemo(() => [...new Map((ds || []).flatMap((b) => b.nhan || []).map((n) => [n.id, n])).values()], [ds]);   // 077: nhãn có trên thẻ
  const coKenh = useMemo(() => (ds || []).some((b) => b.kenh?.length || b.nguon), [ds]);
  const tabLoc = tabLoc_ === 'nguon' && !coKenh ? 'trang_thai' : tabLoc_;   // module không có lead từ kênh: không có tab Nguồn
  // hai tầng: coBo = lọc trong hộp + ô tìm (dải số liệu tính trên đây); loc_ = thêm trạng thái mở / của tôi / quá hạn…
  const coBo = useMemo(() => {
    const tu = tachTim(tim);   // tên khách / lead / deal (không dấu), SĐT, #số, phụ trách, địa chỉ, nguồn, trang, nhãn, giai đoạn
    const tenGd = Object.fromEntries((module?.buoc || []).map((x) => [x.id, x.ten]));
    const [tuNgay, denNgay] = khoangKy(mk);
    const sdt = so_(mk.sdt);   // SĐT nằm trong tiêu đề lead ("Tên — SĐT …"): so chữ số, bỏ dấu cách / chấm
    return (ds || []).filter((b) => (!mk.khu_vuc || (mk.khu_vuc === 'khong' ? !b.khu_vuc_id : b.khu_vuc_id === mk.khu_vuc))
      && (!mk.nguoi || b.phu_trach_id === mk.nguoi)
      && (!sdt || so_(b.tieu_de).includes(sdt) || so_(b.khach_sdt).includes(sdt))
      && (!mk.buoc || b.buoc_id === mk.buoc)
      && (!mk.uu_tien || b.uu_tien === mk.uu_tien)
      && (!mk.nhan || b.nhan?.some((n) => n.id === mk.nhan))
      && (!mk.kenh || (mk.kenh === 'khong' ? !b.kenh?.length : b.kenh?.includes(mk.kenh)))
      && (!mk.trang || b.trang?.includes(mk.trang))
      && (!mk.chua_doc || b.tin_chua_doc > 0)
      && (!tuNgay || ymd(new Date(b.tao_luc)) >= tuNgay)
      && (!denNgay || ymd(new Date(b.tao_luc)) <= denNgay)
      && khopTim(b, tu, tenGd[b.buoc_id]));
  }, [ds, mk, tim, homnay, module?.buoc]);
  const loc_ = useMemo(() => coBo.filter((b) => (loc === 'ket_thuc' ? b.ket_thuc_luc : !b.ket_thuc_luc)
    && (!DIEU_KIEN[loc] || DIEU_KIEN[loc](b, toiId))), [coBo, loc, toiId, homnay]);
  // Dải số liệu (bản vẽ 8b) — theo các ô KPI trên trang CRM của QLCV1, chỉ những số tính được từ thẻ đã tải
  const soLieu = useMemo(() => {
    const loai = Object.fromEntries((module?.buoc || []).map((g) => [g.id, g.loai]));
    const dangMo = coBo.filter((b) => !b.ket_thuc_luc);
    const thang = homnay.slice(0, 7);
    // shortcut: "chốt tháng này" tính theo ngày thẻ kết thúc — chưa có ngày chốt riêng; đổi khi có cột đó
    const ketThang = coBo.filter((b) => b.ket_thuc_luc && ymd(new Date(b.ket_thuc_luc)).startsWith(thang));
    const chot = ketThang.filter((b) => loai[b.buoc_id] === 'thang');
    const tong = (x) => x.reduce((a, b) => a + Number(b.gia_tri || 0), 0);
    return {
      mo: dangMo.length, moi: coBo.filter((b) => ymd(new Date(b.tao_luc)) === homnay).length,
      chuaGiao: dangMo.filter((b) => !b.phu_trach_id).length,
      quaHan: dangMo.filter((b) => nhomHan(b.han_chot, b.han_gio) === 'qua_han').length, denHan: dangMo.filter((b) => nhomHan(b.han_chot, b.han_gio) === 'hom_nay').length,
      cho: dangMo.filter((b) => b.tin_chua_doc > 0).length,
      giaTri: tong(dangMo), chuaGia: dangMo.filter((b) => b.gia_tri == null).length,
      chot: tong(chot), soChot: chot.length, tyLe: ketThang.length ? Math.round((chot.length * 100) / ketThang.length) : null,
    };
  }, [coBo, module, homnay]);
  const [hoiLyDo, hopLyDo] = useHoiLyDo(module?.id);
  const [hoiThang, hopThang] = useHoiThang(module?.chuc_nang?.chung_tu);   // K12: kéo deal sang cột thắng phải hỏi lại
  // C-37: điện thoại chưa chọn lần nào → gọn, để thẻ đầu tiên nằm trong màn đầu
  const [gonSo, setGonSo] = useState(() => { try { const v = localStorage.getItem('module.so_lieu'); return v ? v === 'gon' : !!window.matchMedia?.('(max-width: 639px)').matches; } catch { return false; } });
  // Danh sách: cột người dùng tắt (lưu theo mã module) + trường tự thêm của module (075) làm cột
  const truongDs = useTruong(module?.id);
  const [cotAn, setCotAn] = useState([]);
  useEffect(() => { try { setCotAn(JSON.parse(localStorage.getItem(`module.cot_an.${ma}`)) || []); } catch { setCotAn([]); } }, [ma]);
  const doiCot = (k) => setCotAn((x) => { const m = x.includes(k) ? x.filter((y) => y !== k) : [...x, k]; ghi(`module.cot_an.${ma}`, JSON.stringify(m)); return m; });
  // Mở từ hồ sơ khách ("Tạo thẻ cho khách này"): router state taoChoKhach = { id, ten } → mở hộp tạo thẻ gắn sẵn khách
  const taoChoKhach = viTri.state?.taoChoKhach;
  useEffect(() => {
    if (!taoChoKhach || !module) return;
    if (coQuyen(`${ma}.tao`)) setTao(taoChoKhach);
    diToi({ search: viTri.search }, { replace: true, state: null });   // bỏ state để quay lại / tải lại không mở lần nữa
  }, [taoChoKhach, module]); // eslint-disable-line react-hooks/exhaustive-deps

  // hook phải đứng trước các lệnh return sớm bên dưới
  const [banGiaoLd, setBanGiaoLd] = useState(null);   // 262: { the, buoc } — Sản xuất vào cột "Bàn giao Lắp đặt"
  const [ghiDe, setGhiDe] = useState(null);   // 262: { the, buoc, ly } — cổng giao hàng chặn
  const [banGiao, setBanGiao] = useState(null);   // { the, buoc }: kéo deal vào cột "Bàn giao Sản xuất" khi chưa có thẻ Sản xuất (260)
  const [datHan, setDatHan] = useState(null);   // { id, buocId, ly }: kéo vào giai đoạn bắt đặt hạn mà thẻ chưa có hạn (241)
  if (doiCt) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  // G17: trước đây chuyển về Trang chủ không báo gì — người dùng thấy trang trắng, không biết vì sao
  if (dsModule && !module) return <div className="p-4 md:p-8"><BaoLoi>Công ty đang chọn chưa dùng mục {{ crm: 'CRM', san_xuat: 'Sản xuất', ldvc: 'Lắp đặt – Vận chuyển' }[ma] || 'này'}. Nhờ quản trị bật ở Cấu hình công ty, hoặc đổi sang công ty khác.</BaoLoi>
    <Link to="/dashboard" className="nut nut-phu mt-3">Về Trang chủ</Link></div>;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem mục {module.ten}. Liên hệ quản trị để được phân quyền.</BaoLoi></div>;

  const mau = MAU[module.mau] || MAU.xanh;
  const coTao = coQuyen(`${ma}.tao`);
  const coTien = coQuyen(`${ma}.xem_nhay_cam`);
  const tenBuoc = Object.fromEntries(module.buoc.map((b) => [b.id, b]));
  // CRM ba pipeline (056): Kanban hiện cột của MỘT pipeline (?pipeline=lead|deal|khach). Khách là thẻ đã chốt (cột Hoàn thành) nên
  // tab Khách lấy cả thẻ đã kết thúc; tạo nhanh chỉ ở Lead (thẻ mới luôn bắt đầu từ Lead)
  // 110: công ty có ≥ 2 pipeline (khu vực có giai đoạn riêng) → Kanban bắt chọn một khu vực (?khu_vuc=<id>|chung), không gộp cột.
  // Tab đổi cột chứ không lọc thẻ nên nằm ngoài HopLoc (docs/05 §9); thẻ ở pipeline khác không có cột nên không hiện.
  // 292: pipeline theo phân loại — khoá tab = khu vực (+ ':' + loại); thứ tự: chung trước, rồi khu vực, loại sau
  const khoaPl = (p) => `${p.khu_vuc_id || 'chung'}${p.phan_loai ? `:${p.phan_loai}` : ''}`;
  const plDs = (module.pipeline || []).filter((p) => p.dang_hoat_dong !== false)
    .sort((a, b) => !!a.khu_vuc_id - !!b.khu_vuc_id || !!a.phan_loai - !!b.phan_loai);
  const plKv = plDs.length > 1 ? (plDs.find((p) => khoaPl(p) === tham.get('khu_vuc')) || plDs[0]) : null;
  const buocKv = plKv ? module.buoc.filter((g) => g.pipeline_id === plKv.id) : module.buoc;
  const idKv = new Set(buocKv.map((g) => g.id));
  const doiKv = (p) => setTham((t) => { const x = new URLSearchParams(t); x.set('khu_vuc', khoaPl(p)); return x; }, { replace: true });
  const coPipeline = buocKv.some((g) => g.nhom);
  const pl = coPipeline ? (PIPELINE.some(([k]) => k === tham.get('pipeline')) ? tham.get('pipeline') : 'lead') : null;
  const buocPl = pl ? buocKv.filter((g) => g.nhom === pl) : buocKv;
  const trongPl = (k) => { const id = new Set(buocKv.filter((g) => g.nhom === k).map((g) => g.id)); return (k === 'khach' ? coBo : loc_).filter((b) => id.has(b.buoc_id)); };
  const dsKanban = pl ? trongPl(pl) : loc_.filter((b) => idKv.has(b.buoc_id));
  const doiPl = (k) => setTham((t) => { const x = new URLSearchParams(t); x.set('pipeline', k); return x; }, { replace: true });
  const doiChe = (k) => { ghi(`module.che.${ma}`, k); setTham((t) => { const x = new URLSearchParams(t); x.set('view', k); return x; }, { replace: true }); };
  // 080: ghim riêng từng người; đổi ngay trên màn rồi tải lại để thẻ về đúng chỗ (ghim mới nhất lên đầu)
  async function ghim(id, v) {
    setDs((x) => x.map((b) => (b.id === id ? { ...b, ghim: v } : b)));
    try { await api.put(`/theo-doi-module/ghim/${id}`, { ghim: v }); setLoi(''); } catch (e) { setLoi(loiCua(e)); }
    tai();
  }
  async function chuyenNhanh(id, buocId, lyCo, daDatHan) {
    const b = ds.find((x) => x.id === id); const g = tenBuoc[buocId];
    if (!b || b.buoc_id === buocId) return;
    let ly = lyCo;
    // Lead → Deal / Khách: mở chi tiết thẻ với hộp "Chuyển Lead sang Deal" (yêu cầu, tên Deal, khu vực, phụ trách) thay vì chuyển thẳng
    const nhomCu = tenBuoc[b.buoc_id]?.nhom;
    if (nhomCu === 'lead' && [g.nhom, g.chuyen_sang].some((x) => x === 'deal' || x === 'khach')) {
      setTham((t) => { const x = new URLSearchParams(t); x.set('record', id); x.set('sang_deal', buocId); return x; });
      return;
    }
    if (!daDatHan) {
      if (laThangDeal(tenBuoc[b.buoc_id], g) && !(await hoiThang(id, g.ten, b.tieu_de))) return;
      if (g.loai === 'huy') { ly = await hoiLyDo(`Lý do chuyển "${b.tieu_de}" sang "${g.ten}"`); if (!ly) return; }
      else if (canLyDoLui(module.ma, tenBuoc[b.buoc_id], g, b.ket_thuc_luc)) { ly = await hoiLyDo(`${canLyDoLui(module.ma, tenBuoc[b.buoc_id], g, b.ket_thuc_luc)} — ${b.tieu_de}`, true); if (!ly) return; }   // 486
      else if (g.thu_tu < tenBuoc[b.buoc_id]?.thu_tu && !window.confirm(`Đưa "${b.tieu_de}" lùi về giai đoạn "${g.ten}"?`)) return;
      // 241: giai đoạn "Bắt đặt hạn khi vào" (không tự đặt theo số ngày) mà thẻ chưa có hạn → hỏi hạn trước, Huỷ thì không chuyển
      if (g.bat_han && !b.han_chot && g.han_ngay == null) { setDatHan({ id, buocId, ly }); return; }
    }
    // thẻ chỉ sang cột mới khi máy chủ nhận chuyển — không dời trước rồi bật về (kéo tiếp lúc đó sẽ hỏi lý do lùi sai)
    try {
      await api.post(`/ban-ghi/${id}/chuyen-buoc`, { buoc_id: buocId, ly_do: ly }); setLoi('');
      setDs((x) => x.map((y) => (y.id === id ? { ...y, buoc_id: buocId } : y)));
      // 241: giai đoạn "Tự mở tạo lịch hẹn" → mở chi tiết thẻ, form lịch hẹn tự mở (ChiTietBanGhi đọc ?hen=1 rồi xoá)
      if (g.tao_lich_hen) setTham((t) => { const x = new URLSearchParams(t); x.set('record', id); x.set('hen', '1'); return x; });
    } catch (e) {
      const m = loiCua(e);
      if (m.startsWith(LOI_BAN_GIAO)) setBanGiao({ the: b, buoc: g });
      else if (m.startsWith(LOI_BAN_GIAO_LD)) setBanGiaoLd({ the: b, buoc: g });
      else if (m.startsWith(LOI_CONG) && coQuyen('ldvc.ghi_de_cong')) setGhiDe({ the: b, buoc: g, ly: m, Hop: HopGhiDeCong });   // 298: cùng quyền với chi tiết thẻ (275)
      else if (m.startsWith(LOI_NGHIEM_THU)) setGhiDe({ the: b, buoc: g, ly: m, Hop: HopNghiemThu });   // 495: chặn mềm nghiệm thu, ghi lý do
      else setLoi(m);
    }
    tai();
  }
  const datHanRoiChuyen = async (ngay, gio) => {
    try { await api.patch(`/ban-ghi/${datHan.id}`, { han_chot: ngay, han_gio: gio }); } catch (e) { return loiCua(e); }
    const { id, buocId, ly } = datHan;
    setDatHan(null);
    chuyenNhanh(id, buocId, ly, true);
    return '';
  };
  // Thao tác nhanh trên thẻ Kanban (sửa giá trị, bình luận): lỗi thì báo, xong thì tải lại.
  async function lamMot(goi) {
    try { await goi(); setLoi(''); tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; }
  }
  async function taoNhanh(tieuDe, buocId) {
    try { await api.post('/ban-ghi', { cong_ty_id: congTy.id, module_id: module.id, tieu_de: tieuDe, buoc_id: buocId }); tai(); return true; }
    catch (e) { setLoi(loiCua(e)); return false; }
  }

  // Cột Danh sách (sau "Tên thẻ"): o = ô trên bảng, csv = giá trị khi xuất. Ngày trong CSV cũng dd/mm/yyyy (docs/05).
  const soNgay = (b) => (b.ket_thuc_luc || !b.vao_buoc_luc ? null : Math.round((new Date(homnay) - new Date(ymd(new Date(b.vao_buoc_luc)))) / 864e5));
  const giaTriTruong = (b, t) => { const v = b.truong?.[t.id]; return v == null || v === '' ? '' : Array.isArray(v) ? v.join(', ') : t.kieu === 'tien' ? tien(v) : t.kieu === 'ngay' ? ngayVN(v) : String(v); };
  const hanCua = (b) => (!b.ket_thuc_luc && b.han_chot ? nhomHan(b.han_chot, b.han_gio) : null);
  const COT = [
    { k: 'buoc', t: 'Giai đoạn', csv: (b) => tenBuoc[b.buoc_id]?.ten, o: (b) => { const g = tenBuoc[b.buoc_id]; return <Nhan mau={g?.loai === 'thang' ? 'xanh' : g?.loai === 'huy' ? 'do' : 'lam'}>{g?.ten || '—'}</Nhan>; } },
    { k: 'so_ngay', t: 'Số ngày ở giai đoạn', phai: true, csv: soNgay, o: (b) => { const n = soNgay(b); return n == null ? <span className="text-slate-400">—</span> : <span className={clsx('so', n >= 7 ? 'font-semibold text-amber-600' : 'text-slate-600')} title={`Vào giai đoạn ${ngayCuaLuc(b.vao_buoc_luc)}`}>{n}</span>; } },
    // 181/183: chỉ hiện khi đang xem thẻ đã thua có lý do (lọc "Đã kết thúc")
    loc_.some((b) => b.ly_do_ket_thuc) && { k: 'ly_do', t: 'Lý do kết thúc', csv: (b) => b.ly_do_ket_thuc, o: (b) => <span className="text-slate-600">{b.ly_do_ket_thuc || '—'}</span> },
    coKenh && { k: 'nguon', t: 'Nguồn', csv: (b) => (b.trang || []).join(', ') || b.nguon, o: (b) => <span className="text-slate-600"><NguonLead b={b} /></span> },
    coKenh && { k: 'khach_nhan', t: 'Khách nhắn', csv: (b) => b.tin_cuoi_khach && ngayCuaLuc(b.tin_cuoi_khach), o: (b) => <span className="so text-slate-500">{b.tin_cuoi_khach ? ngayCuaLuc(b.tin_cuoi_khach) : '—'}</span> },
    khuVuc && { k: 'khu_vuc', t: 'Khu vực', csv: (b) => khuVuc[b.khu_vuc_id], o: (b) => <span className="text-slate-500">{khuVuc[b.khu_vuc_id] || '—'}</span> },
    nhanDs.length > 0 && { k: 'nhan', t: 'Nhãn', csv: (b) => (b.nhan || []).map((n) => n.ten).join(', '), o: (b) => <span className="flex flex-wrap gap-1">{(b.nhan || []).map((n) => <Nhan key={n.id} mau={n.mau}>{n.ten}</Nhan>)}</span> },
    { k: 'phu_trach', t: 'Phụ trách', csv: (b) => b.phu_trach, o: (b) => (b.phu_trach
      ? <span className="flex items-center gap-2"><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" />{b.phu_trach}</span>
      : <span className="flex items-center gap-1.5 text-amber-600"><span className="size-1.5 rounded-full bg-amber-500" aria-hidden />Chưa giao</span>) },
    { k: 'han', t: 'Hạn', csv: (b) => b.han_chot && chuHanThe(b.han_chot, b.han_gio), o: (b) => { const han = hanCua(b); return <span className="so">{!b.han_chot ? <span className="text-slate-400">—</span>
      : han === 'qua_han' ? <Nhan mau="do">{chuHanThe(b.han_chot, b.han_gio)}</Nhan> : han === 'hom_nay' ? <Nhan mau="vang">Hôm nay{b.han_gio && ` ${b.han_gio}`}</Nhan>
      : <span className="text-slate-600">{chuHanThe(b.han_chot, b.han_gio)}</span>}</span>; } },
    coTien && { k: 'gia_tri', t: 'Giá trị', phai: true, csv: (b) => b.gia_tri, o: (b) => <span className="so font-semibold">{tien(b.gia_tri)}</span> },
    ...truongDs.map((t) => ({ k: `truong.${t.id}`, t: t.ten, csv: (b) => giaTriTruong(b, t), o: (b) => <span className="text-slate-600">{giaTriTruong(b, t) || '—'}</span> })),
    { k: 'cap_nhat', t: 'Cập nhật', csv: (b) => ngayCuaLuc(b.cap_nhat_luc), o: (b) => <span className="text-slate-500">{ngayCuaLuc(b.cap_nhat_luc)}</span> },
  ].filter(Boolean);
  const cotHien = COT.filter((c) => !cotAn.includes(c.k));
  const xuat = () => taiCsv(`${ma}-${homnay}.csv`, [['Số', 'Tên thẻ', 'SĐT', ...cotHien.map((c) => c.t)],
    ...loc_.map((b) => { const { ten, sdt } = tachSdt(b.tieu_de); return [b.so, ten, b.khach_sdt || sdt, ...cotHien.map((c) => c.csv(b))]; })]);

  const theMo = mo && ds?.find((b) => b.id === mo);
  const datMk = (x) => setMk((m) => ({ ...m, ...x }));
  const xoaLoc = () => { setLoc('tat_ca'); setMk(MK0); };
  const chips = [
    ...(loc === 'tat_ca' ? [] : [{ khoa: 'trang_thai', nhan: LOC.find(([k]) => k === loc)[1], bo: () => setLoc('tat_ca') }]),
    ...(mk.khu_vuc ? [{ khoa: 'khu_vuc', nhan: mk.khu_vuc === 'khong' ? 'Chưa gán khu vực' : 'Khu vực: ' + (khuVucDs.find((k) => k.id === mk.khu_vuc)?.ten || '…'), bo: () => datMk({ khu_vuc: '' }) }] : []),
    ...(mk.nguoi ? [{ khoa: 'nguoi', nhan: 'Phụ trách: ' + (nguoiDs.find((n) => n.id === mk.nguoi)?.ho_ten || '…'), bo: () => datMk({ nguoi: '' }) }] : []),
    ...(mk.nhan ? [{ khoa: 'nhan', nhan: 'Nhãn: ' + (nhanDs.find((n) => n.id === mk.nhan)?.ten || '…'), bo: () => datMk({ nhan: '' }) }] : []),
    ...(so_(mk.sdt) ? [{ khoa: 'sdt', nhan: 'SĐT: ' + mk.sdt.trim(), bo: () => datMk({ sdt: '' }) }] : []),
    ...(mk.buoc ? [{ khoa: 'buoc', nhan: 'Giai đoạn: ' + (tenBuoc[mk.buoc]?.ten || '…'), bo: () => datMk({ buoc: '' }) }] : []),
    ...(mk.uu_tien ? [{ khoa: 'uu_tien', nhan: 'Ưu tiên: ' + UU_TIEN[mk.uu_tien][0].toLowerCase(), bo: () => datMk({ uu_tien: '' }) }] : []),
    ...(mk.kenh ? [{ khoa: 'kenh', nhan: mk.kenh === 'khong' ? tenKenh(mk.kenh) : 'Kênh: ' + tenKenh(mk.kenh), bo: () => datMk({ kenh: '' }) }] : []),
    ...(mk.trang ? [{ khoa: 'trang', nhan: 'Trang: ' + mk.trang, bo: () => datMk({ trang: '' }) }] : []),
    ...(mk.chua_doc ? [{ khoa: 'chua_doc', nhan: 'Khách đang chờ', bo: () => datMk({ chua_doc: false }) }] : []),
    ...(mk.ky ? [{ khoa: 'ky', nhan: nhanKy(mk), bo: () => datMk({ ky: '', tu: '', den: '' }) }] : []),
  ];

  return (
    <div className="flex min-h-full flex-col p-4 md:p-6">
      {/* Hàng 1 (bản vẽ 01/03): ● tên module · kiểu xem | nút tạo — ô tìm xuống thanh lọc cho đủ rộng */}
      <div className="mb-4 flex flex-wrap items-center gap-x-4 gap-y-3">
        <h1 className="flex items-center gap-2.5 text-2xl font-bold tracking-[-0.02em] sm:text-[30px]"><span className={clsx('size-3 shrink-0 rounded-full', mau.cham)} aria-hidden />{module.ten}</h1>
        <div className="inline-flex rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kiểu xem">
          {KIEU.filter(([k]) => k !== 'lich' || module.chuc_nang?.lich).map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={che === k} aria-label={t} onClick={() => doiChe(k)}
              className={clsx('flex items-center gap-1.5 rounded-lg px-3.5 py-1.5 text-[13.5px] font-semibold transition', che === k ? 'bg-accent-600 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
              <Icon className="size-4 sm:hidden" aria-hidden /><span className="hidden sm:inline">{t}</span></button>))}
        </div>
        <div className="flex min-w-0 flex-1 items-center justify-end gap-2">
          {che !== 'overview' && <p className="hidden min-w-0 max-w-[18rem] truncate text-[12px] text-slate-400 lg:block" title={congTy.ten}>{congTy.ten}{capNhat && <> · cập nhật <span className="so">{capNhat}</span></>}</p>}
          {ma === 'marketing' && <Link to="/modules/marketing/social" className="nut nut-phu" aria-label="Mạng xã hội"><Share2 className="size-4" aria-hidden /><span className="max-sm:sr-only">Mạng xã hội</span></Link>}
          {coTao && <button onClick={() => setTao(true)} data-huong-dan="tao-ban-ghi" className="nut nut-chinh shrink-0"><Plus className="size-4" aria-hidden />Tạo thẻ</button>}
        </div>
      </div>
      {/* Hàng 2: một thẻ gom khu vực · pipeline (đổi cột, không phải lọc) | bộ lọc + chip | công ty · giờ tải */}
      {che !== 'overview' && <div className="the mb-4 flex flex-wrap items-center gap-x-3 gap-y-2.5 px-4 py-3">
        {che === 'kanban' && plKv && (
          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Khu vực">
            {plDs.map((p) => (
              <button key={p.id} role="tab" aria-selected={plKv.id === p.id} onClick={() => doiKv(p)} title={`Cột theo pipeline "${p.ten}"`}
                className={clsx('shrink-0 rounded-lg px-3.5 py-1.5 text-[13px] font-semibold', plKv.id === p.id ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
                {[p.khu_vuc_id ? (khuVucDs.find((k) => k.id === p.khu_vuc_id)?.ten || p.ten) : 'Chung', p.phan_loai].filter(Boolean).join(' · ')}</button>))}
          </div>)}
        {che === 'kanban' && pl && (
          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Pipeline">
            {PIPELINE.map(([k, t]) => (
              <button key={k} role="tab" aria-selected={pl === k} onClick={() => doiPl(k)}
                className={clsx('flex shrink-0 items-center gap-2 rounded-lg px-3.5 py-1.5 text-[13.5px] font-semibold', pl === k ? 'bg-navy-900 text-white shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
                {t}<span className={clsx('so rounded-full px-1.5 text-[11.5px]', pl === k ? 'bg-white/20' : 'bg-white text-slate-500')}>{trongPl(k).length}</span></button>))}
          </div>)}
        {che === 'kanban' && (plKv || pl) && <span className="hidden h-6 w-px bg-slate-200 sm:block" aria-hidden />}
        <OTimGoiY tim={tim} setTim={setTim} ds={ds} tenBuoc={tenBuoc} onMo={moBg} />
        <HopLoc khoa={`module.${ma}`} tieuDe="Bộ lọc" rong={380} onXoa={xoaLoc} chip={chips}>
          {/* tab dính trên cùng vùng cuộn của hộp */}
          <div role="tablist" aria-label="Nhóm bộ lọc" className="an-thanh-cuon sticky -top-3 z-10 -mx-3 -mt-3 flex gap-1 overflow-x-auto border-b border-slate-100 bg-white px-3 pb-2 pt-3">
            {TAB_LOC.filter(([k]) => k !== 'nguon' || coKenh).map(([k, t, khoa]) => {
              const n = chips.filter((c) => khoa.includes(c.khoa)).length;
              return (
                <button key={k} type="button" role="tab" aria-selected={tabLoc === k} onClick={() => setTabLoc(k)}
                  className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-[13px] font-semibold transition',
                    tabLoc === k ? 'bg-accent-50 text-accent-700' : 'text-slate-600 hover:bg-slate-100')}>
                  {t}{n > 0 && <span className="so rounded-full bg-accent-600 px-1.5 text-[11px] font-bold text-white">{n}</span>}</button>);
            })}
          </div>
          {tabLoc === 'trang_thai' && (
            <div role="radiogroup" aria-label="Trạng thái thẻ" className="grid grid-cols-2 gap-1.5">
              {LOC.map(([k, t]) => (
                <button key={k} role="radio" aria-checked={loc === k} onClick={() => setLoc(k)}
                  className={clsx('flex items-center gap-2 rounded-lg border px-2.5 py-2 text-left text-[13px] font-semibold',
                    loc === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-700 hover:bg-slate-50')}>
                  <span className="min-w-0 flex-1 truncate">{t}</span>
                  <span className={clsx('so rounded-full px-1.5 text-[11px]', k === 'qua_han' && dem[k] ? 'bg-rose-100 text-rose-700' : loc === k ? 'bg-white text-accent-700' : 'bg-slate-100 text-slate-500')}>{dem[k]}</span></button>))}
            </div>)}
          {tabLoc === 'pham_vi' && (
            <div className="space-y-2.5">
              {/* công ty không phải lọc trên dữ liệu đã tải: đổi là đổi công ty đang chọn */}
              {dsCongTy.length > 1 && <label className="block"><span className="nhan-truong">Công ty</span>
                <select value={congTy.id} onChange={(e) => chonCongTy(e.target.value)} className="o-nhap !h-9 text-[13px]">
                  {dsCongTy.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>}
              {khuVucDs.length > 0 && <label className="block"><span className="nhan-truong">Khu vực</span>
                <select value={mk.khu_vuc} onChange={(e) => datMk({ khu_vuc: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi khu vực</option>
                  {khuVucDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}
                  <option value="khong">Chưa gán khu vực</option></select></label>}
              <label className="block"><span className="nhan-truong">Người phụ trách</span>
                <select value={mk.nguoi} onChange={(e) => datMk({ nguoi: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi người</option>
                  {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}{n.id === toiId ? ' (tôi)' : ''}</option>)}</select></label>
            </div>)}
          {tabLoc === 'the' && (
            <div className="space-y-2.5">
              <label className="block"><span className="nhan-truong">Giai đoạn</span>
                <select value={mk.buoc} onChange={(e) => datMk({ buoc: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi giai đoạn</option>
                  {module.buoc.map((g) => <option key={g.id} value={g.id}>{g.ten}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Ưu tiên</span>
                <select value={mk.uu_tien} onChange={(e) => datMk({ uu_tien: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi mức</option>
                  {Object.entries(UU_TIEN).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}</select></label>
              {nhanDs.length > 0 && <label className="block"><span className="nhan-truong">Nhãn</span>
                <select value={mk.nhan} onChange={(e) => datMk({ nhan: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi nhãn</option>
                  {nhanDs.map((n) => <option key={n.id} value={n.id}>{n.ten}</option>)}</select></label>}
              <label className="block"><span className="nhan-truong">SĐT khách</span>
                <input type="search" inputMode="tel" value={mk.sdt} onChange={(e) => datMk({ sdt: e.target.value })} placeholder="Gõ vài số, vd 0903 948" className="o-nhap so !h-9 text-[13px]" /></label>
            </div>)}
          {tabLoc === 'nguon' && coKenh && (
            <div className="space-y-2.5">
              <label className="block"><span className="nhan-truong">Kênh</span>
                <select value={mk.kenh} onChange={(e) => datMk({ kenh: e.target.value, trang: '' })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi kênh</option>
                  {Object.entries(KENH).map(([k, v]) => <option key={k} value={k}>{v.ten}</option>)}
                  <option value="khong">Không qua kênh</option></select></label>
              {trangDs.length > 1 && <label className="block"><span className="nhan-truong">Trang / OA</span>
                <select value={mk.trang} onChange={(e) => datMk({ trang: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Mọi Trang / OA</option>
                  {trangDs.map((t) => <option key={t} value={t}>{t}</option>)}</select></label>}
              <label className="flex items-center gap-2 rounded-lg border border-slate-200 px-3 py-2 text-[13px] font-medium text-slate-700">
                <input type="checkbox" checked={mk.chua_doc} onChange={(e) => datMk({ chua_doc: e.target.checked })} className="size-4 accent-accent-600" />
                <span className="flex-1">Khách đang chờ trả lời</span>
                <span className={clsx('so rounded-full px-1.5 text-[11px]', dem.chua_doc ? 'bg-rose-100 text-rose-700' : 'bg-slate-100 text-slate-500')}>{dem.chua_doc}</span></label>
            </div>)}
          {tabLoc === 'thoi_gian' && (
            <div className="space-y-2.5">
              <div className="grid grid-cols-2 gap-1.5">
                {KY.map(([k, t]) => (
                  <button key={k} type="button" aria-pressed={mk.ky === k} onClick={() => datMk({ ky: k, ...(k !== 'tuy' && { tu: '', den: '' }) })}
                    className={clsx('rounded-lg border px-2.5 py-2 text-[13px] font-semibold',
                      mk.ky === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-700 hover:bg-slate-50')}>{t}</button>))}
              </div>
              {mk.ky === 'tuy' && (
                <div className="grid grid-cols-2 gap-2">
                  <label className="block"><span className="nhan-truong">Từ ngày</span>
                    <ONgay value={mk.tu} onChange={(e) => datMk({ tu: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
                  <label className="block"><span className="nhan-truong">Đến ngày</span>
                    <ONgay value={mk.den} onChange={(e) => datMk({ den: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
                </div>
              )}
            </div>)}
        </HopLoc>
      </div>}
      {che !== 'overview' && ds && <DaiSoLieu gon={gonSo} doiGon={() => { ghi('module.so_lieu', gonSo ? 'mo' : 'gon'); setGonSo(!gonSo); }} o={[
        { nhan: 'Thẻ đang mở', so: soLieu.mo, ghiChu: soLieu.moi ? `+${soLieu.moi} thẻ mới hôm nay` : 'chưa có thẻ mới hôm nay', mauGhi: soLieu.moi && 'text-emerald-600', bam: () => setLoc('tat_ca') },
        { nhan: 'Chưa giao', so: soLieu.chuaGiao, mau: soLieu.chuaGiao && 'text-amber-500', ghiChu: 'cần chia người phụ trách', bam: () => setLoc('chua_giao') },
        { nhan: 'Quá hạn', so: soLieu.quaHan, mau: soLieu.quaHan && 'text-rose-600', ghiChu: `${soLieu.denHan} thẻ đến hạn hôm nay`, bam: () => setLoc('qua_han') },
        ...(coKenh ? [{ nhan: 'Khách đang chờ', so: soLieu.cho, ghiChu: 'khách nhắn chưa trả lời', bam: () => datMk({ chua_doc: true }) }] : []),
        ...(coTien ? [
          { nhan: 'Giá trị đang theo', so: `${tienGon(soLieu.giaTri)} đ`, tieuDe: tien(soLieu.giaTri), ghiChu: `${soLieu.chuaGia} thẻ chưa định giá` },
          { nhan: 'Đã chốt tháng này', so: `${tienGon(soLieu.chot)} đ`, tieuDe: tien(soLieu.chot), mau: 'text-emerald-600',
            ghiChu: `${soLieu.soChot} thẻ${soLieu.tyLe != null ? ` · tỷ lệ chốt ${soLieu.tyLe}%` : ''}` },
        ] : []),
      ]} />}
      <BaoLoi>{loi}</BaoLoi>
      {tbLoat && <p role="status" className="mb-2 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tbLoat}</p>}

      {che === 'overview' ? <div className="space-y-6">
        {ma === 'san_xuat' && <TongQuanXuong ds={ds} buoc={buocKv} truongDs={truongDs} onMo={moBg} />}
        <TongQuan congTyId={congTy.id} moduleId={module.id} laCrm={ma === 'crm'} onMo={moBg} /></div> : !ds ? <div className="h-72 animate-pulse rounded-xl bg-slate-100" /> : (
        <div className="min-w-0 flex-1">
          {ma === 'san_xuat' && !ds.length && !coTao && <p role="status" className="mb-3 rounded-lg bg-amber-50 px-3 py-2.5 text-[13px] text-amber-800">Bạn chưa được giao lệnh sản xuất nào. Hỏi quản đốc xưởng để được giao việc.</p>}
          {che === 'kanban' && <Kanban buoc={buocPl} ds={dsKanban} hienKetThuc={loc === 'ket_thuc' || pl === 'khach'} onMo={moBg} onChuyen={chuyenNhanh} onTao={taoNhanh}
            coTao={coTao && loc === 'tat_ca' && (!pl || pl === 'lead')} khuVuc={khuVuc}
            onLam={lamMot} coSua={coQuyen(`${ma}.sua`)} onGhim={ghim} tim={tim.trim()} khac={khac} onKeo={setKeoId} canhBao={ma === 'san_xuat' || ma === 'ldvc'} sx={ma === 'san_xuat'} />}

          {che === 'list' && (
            <>
            {/* chọn cột (bảng máy tính) + xuất CSV đúng các cột đang hiện, theo bộ lọc đang áp */}
            <div className="mb-2 flex items-center justify-end gap-2">
              <details className="relative hidden md:block">
                <summary className="nut nut-phu !h-9 cursor-pointer list-none text-[13px]"><Columns3 className="size-4" aria-hidden />Cột</summary>
                <div className="the absolute right-0 z-20 mt-1 max-h-80 w-60 space-y-0.5 overflow-y-auto p-2" role="group" aria-label="Cột hiện trên bảng">
                  {COT.map((c) => (
                    <label key={c.k} className="flex cursor-pointer items-center gap-2 rounded px-2 py-1.5 text-[13px] text-slate-700 hover:bg-slate-50">
                      <input type="checkbox" checked={!cotAn.includes(c.k)} onChange={() => doiCot(c.k)} className="size-4 accent-accent-600" />{c.t}</label>))}
                </div>
              </details>
              <button type="button" onClick={xuat} disabled={!loc_.length} className="nut nut-phu !h-9 text-[13px]"><Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
            </div>
            {/* điện thoại (bản vẽ m3): mỗi thẻ một ô — ô chọn, tên #số, SĐT · nguồn, chân hạn + phụ trách */}
            <ul className="space-y-2 md:hidden" aria-label="Danh sách thẻ">
              {loc_.map((b) => {
                const g = tenBuoc[b.buoc_id]; const { ten, sdt } = tachSdt(b.tieu_de); const sdtKhach = b.khach_sdt || sdt;
                const han = !b.ket_thuc_luc && b.han_chot ? nhomHan(b.han_chot, b.han_gio) : null; const chonRoi = chon.includes(b.id);
                return (
                  <li key={b.id} className={clsx('the relative overflow-hidden', chonRoi && '!border-accent-200 !bg-accent-50/60')}>
                    <div className="flex items-start gap-3 px-4 pb-2.5 pt-3.5">
                      <input type="checkbox" aria-label={`Chọn #${b.so}`} className="relative z-10 mt-0.5 size-5 shrink-0 accent-accent-600"
                        checked={chonRoi} onChange={(e) => setChon((c) => (e.target.checked ? [...c, b.id] : c.filter((x) => x !== b.id)))} />
                      <div className="min-w-0 flex-1">
                        <button type="button" onClick={() => moBg(b.id)} title={b.tieu_de}
                          className="block w-full truncate text-left text-[15px] font-semibold text-slate-900 after:absolute after:inset-0">{ten} <span className="so font-normal text-slate-400">#{b.so}</span></button>
                        <p className="so mt-0.5 truncate text-[13px] text-slate-600">{sdtKhach}{sdtKhach && (b.trang?.length || b.nguon) && <span className="text-slate-300"> · </span>}
                          <span className="text-slate-500">{b.trang?.join(', ') || (b.nguon && <NguonLead b={b} />)}</span></p>
                      </div>
                      <Nhan mau={g?.loai === 'thang' ? 'xanh' : g?.loai === 'huy' ? 'do' : 'lam'}>{g?.ten || '—'}</Nhan>
                    </div>
                    <div className="ml-12 flex items-center gap-2 rounded-tl-xl bg-slate-50 px-4 py-2 text-[13px]">
                      <span className={clsx('so flex-1', han === 'qua_han' ? 'font-semibold text-rose-600' : han === 'hom_nay' ? 'font-semibold text-amber-600' : 'text-slate-500')}>
                        {!b.han_chot ? 'Chưa có hạn' : han === 'hom_nay' ? `Hôm nay${b.han_gio ? ` ${b.han_gio}` : ''}` : chuHanThe(b.han_chot, b.han_gio)}</span>
                      {b.phu_trach ? <span className="flex min-w-0 items-center gap-1.5 text-slate-700"><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" /><span className="truncate">{b.phu_trach}</span></span>
                        : <span className="flex items-center gap-1.5 text-amber-600"><span className="size-1.5 rounded-full bg-amber-500" aria-hidden />Chưa giao</span>}
                    </div>
                  </li>);
              })}
              {!loc_.length && <li className="the p-10 text-center text-[13px] text-slate-500">Không có bản ghi nào.</li>}
            </ul>
            <div className="the hidden overflow-x-auto md:block">
              {/* bản vẽ 03: cột Tên thẻ rộng nhất (#số · SĐT dòng dưới), các cột khác một dòng */}
              <table className="w-full min-w-[1040px] text-[13px]">
                <thead className="text-left">
                  <tr><th className={clsx(TH, 'w-10 pl-4')}><input type="checkbox" aria-label="Chọn tất cả" className="size-4 accent-accent-600"
                    checked={loc_.length > 0 && chon.length === loc_.length} onChange={(e) => setChon(e.target.checked ? loc_.map((b) => b.id) : [])} /></th>
                    <th className={clsx(TH, 'min-w-[260px] px-3')}>Tên thẻ</th>
                    {cotHien.map((c) => <th key={c.k} className={clsx(TH, 'whitespace-nowrap px-3 last:pr-4', c.phai && 'text-right')}>{c.t}</th>)}</tr></thead>
                <tbody className="divide-y divide-slate-100">
                  {loc_.map((b) => {
                    const { ten, sdt } = tachSdt(b.tieu_de); const sdtKhach = b.khach_sdt || sdt;
                    return (
                    <tr key={b.id} onClick={() => moBg(b.id)} className={clsx('group cursor-pointer align-middle hover:bg-accent-50/40', chon.includes(b.id) && 'bg-accent-50/60')}>
                      <td className="pl-4" onClick={(e) => e.stopPropagation()}><input type="checkbox" aria-label={`Chọn #${b.so}`} className="size-4 accent-accent-600"
                        checked={chon.includes(b.id)} onChange={(e) => setChon((c) => (e.target.checked ? [...c, b.id] : c.filter((x) => x !== b.id)))} /></td>
                      <td className="px-3 py-3"><span className="flex items-start gap-1.5">
                        <NutGhim ghim={b.ghim} onClick={() => ghim(b.id, !b.ghim)} className={clsx('-ml-1 shrink-0', !b.ghim && 'opacity-0 group-hover:opacity-100 focus-visible:opacity-100')} />
                        <span className="min-w-0 flex-1">
                          <span className="flex flex-wrap items-center gap-1.5 font-semibold text-slate-900" title={b.tieu_de}>{ten}
                            {!b.ket_thuc_luc && ymd(new Date(b.tao_luc)) === homnay && <Nhan mau="do">MỚI</Nhan>}
                            {b.uu_tien === 'cao' && <span className="text-[11px] font-bold text-rose-600">Ưu tiên cao</span>}
                            {b.tin_chua_doc > 0 && <span className="so rounded-full bg-rose-500 px-1.5 text-[11px] font-bold text-white" title="Tin khách chưa đọc">{b.tin_chua_doc}</span>}</span>
                          <span className="so mt-0.5 block whitespace-nowrap text-[12px] text-slate-500">#{b.so}{sdtKhach && ` · ${sdtKhach}`}</span>
                        </span></span></td>
                      {cotHien.map((c) => <td key={c.k} className={clsx('px-3 py-3 last:pr-4', c.k !== 'nhan' && c.k !== 'nguon' && 'whitespace-nowrap', c.phai && 'text-right')}>{c.o(b)}</td>)}
                    </tr>); })}
                </tbody>
              </table>
              {!loc_.length && <p className="p-10 text-center text-[13px] text-slate-500">Không có bản ghi nào.</p>}
              {loc_.length > 0 && <p className="border-t border-slate-100 px-4 py-3 text-[13px] text-slate-500">Đang hiển thị <b className="so text-slate-900">{loc_.length}</b> thẻ</p>}
            </div>
            </>
          )}
          {che === 'list' && chon.length > 0 && <ThanhHangLoat chon={chon} nguoiDs={nguoiDs} buoc={buocKv} toiId={toiId} hoiLyDo={hoiLyDo} boChon={() => setChon([])}
            xong={({ tb, loi: l }) => { setTbLoat(tb); setLoi(l); setChon([]); tai(); }} />}

          {che === 'lich' && <LichThang ds={loc_} tenBuoc={tenBuoc} onMo={moBg} />}
          {che === 'activity' && (
            <div className="flex snap-x snap-mandatory gap-3 overflow-x-auto pb-3 sm:snap-none">
              {NHOM_HAN.map(([k, t, m]) => {
                const x = loc_.filter((b) => !b.ket_thuc_luc && nhomHan(b.han_chot, b.han_gio) === k);
                return (
                  <section key={k} className="flex w-[85vw] max-w-[300px] shrink-0 snap-start flex-col rounded-2xl border border-slate-200/80 bg-slate-50 p-2.5 sm:w-[300px]" aria-label={t}>
                    <header className="mb-2.5 flex items-center gap-2 border-b border-slate-200/80 px-1.5 pb-2.5 pt-1">
                      <span className={clsx('size-2 shrink-0 rounded-full bg-current', m)} aria-hidden />
                      <h3 className={clsx('text-[15px] font-semibold', m)}>{t}</h3>
                      <span className="so rounded-full bg-slate-200/70 px-2 py-px text-[12px] font-semibold text-slate-600">{x.length}</span></header>
                    <div className="flex flex-col gap-2">{x.map((b) => (
                      <div key={b.id}><div className="mb-1 px-1.5 text-[11px] font-semibold uppercase tracking-wide text-slate-400">{tenBuoc[b.buoc_id]?.ten}</div><TheBanGhi b={b} onMo={moBg} kv={khuVuc?.[b.khu_vuc_id]} /></div>))}
                      {!x.length && <p className="rounded-xl border border-dashed border-slate-300/80 py-8 text-center text-[12px] text-slate-400">Trống</p>}</div>
                  </section>
                );
              })}
            </div>
          )}
        </div>
      )}

      {loc !== 'ket_thuc' && (che === 'kanban' || che === 'list') && dem.ket_thuc > 0 && (
        <button onClick={() => setLoc('ket_thuc')} className="mt-2 flex items-center gap-1.5 self-start text-[12.5px] font-semibold text-slate-500 hover:text-accent-700"><Eye className="size-4" aria-hidden />Xem {dem.ket_thuc} bản ghi đã kết thúc</button>)}
      {loc === 'ket_thuc' && <button onClick={() => setLoc('tat_ca')} className="mt-2 flex items-center gap-1.5 self-start text-[12.5px] font-semibold text-slate-500 hover:text-accent-700"><EyeOff className="size-4" aria-hidden />Ẩn bản ghi đã kết thúc</button>}

      {tao && <TaoMoi module={module} congTyId={congTy.id} nguoiDs={nguoiDs} toiId={toiId} coTien={coTien} khach={tao === true ? null : tao} dong={() => setTao(false)}
        dsMo={ds} tenBuoc={tenBuoc} moThe={(id) => { setTao(false); moBg(id); }}
        xong={(id) => { setTao(false); tai(); moBg(id); }} />}
      {hopLyDo}{hopThang}
      {datHan && <HopDatHan buoc={tenBuoc[datHan.buocId]} dong={() => setDatHan(null)} luu={datHanRoiChuyen} />}
      {banGiaoLd && <HopBanGiaoLD the={banGiaoLd.the} buoc={banGiaoLd.buoc} dong={() => setBanGiaoLd(null)} xong={() => { setBanGiaoLd(null); setLoi(''); tai(); }} />}
      {ghiDe && <ghiDe.Hop the={ghiDe.the} buoc={ghiDe.buoc} lyDoChan={ghiDe.ly} dong={() => setGhiDe(null)} xong={() => { setGhiDe(null); setLoi(''); tai(); }} />}
      {banGiao && <HopBanGiaoSX the={banGiao.the} buoc={banGiao.buoc} dong={() => setBanGiao(null)} xong={(tb) => { setBanGiao(null); setLoi(tb || ''); tai(); }} />}
      {/* key theo id thẻ: đổi thẻ khi ngăn đang mở (link thẻ liên kết, thông báo) thì tab / nháp / tóm tắt của thẻ cũ không còn lại.
          Ghim chỉ biết được khi thẻ nằm trong danh sách đang tải (thẻ đã kết thúc bị ẩn thì không có nút ghim trong chi tiết). */}
      {mo && <ChiTietBanGhi key={mo} id={mo} module={module} nguoiDs={nguoiDs} khuVucDs={khuVucDs} dong={() => moBg(null)} daDoi={tai}
        ghim={theMo?.ghim} onGhim={theMo && ((v) => ghim(mo, v))} khac={khac[mo]} />}
    </div>
  );
}
