import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowRight, CalendarClock, ChevronLeft, ChevronRight, CheckCircle2, Clock, Flag, Inbox, MapPin, Truck, MessageSquare, MessagesSquare, Pencil, Pin, Plus, UserPlus, X, XCircle } from 'lucide-react';
import { mauGd } from '../../lib/mauGiaiDoan';
import api from '../../lib/api';
import { chuCaiDau, gioNgayVN, homNay, ngayCuaLuc, ngayVN } from '../../lib/dinhDang';
import { ymd } from '../../lib/lich';
import { chuHanThe, ketThuc, nhomHan, TEN_PIPELINE } from '../../lib/module';
import { ChuCai, Nhan } from '../HuyHieu';
import { kenhCua } from '../mxh/kenh';
import { sauNgayLap } from '../../lib/manXuong';
import DangTuongTac from './DangTuongTac';
import { NhanCanhBao, useCanhBao } from './NhanCanhBao';

// Lead tự tạo có tiêu đề "Tên — SĐT[ tin đầu]": tên khách làm tiêu đề, SĐT xuống dòng riêng, tin đầu không hiện trên thẻ (xem trong chi tiết).
export const tachSdt = (t) => {
  const m = /^(.+?)\s+—\s+(?:s[đd]t:?\s*)?(\+?\d[\d .]{6,13}\d)(?:[\s,]+\D.*)?$/i.exec(t);
  return m ? { ten: m[1], sdt: m[2] } : { ten: t };
};
// "Vừa xong / 5 phút / 3 giờ / 2 ngày" — để biết thẻ nằm yên bao lâu
function truoc(luc) {
  const p = Math.floor((Date.now() - new Date(luc)) / 60000);
  if (p < 1) return 'Vừa xong';
  if (p < 60) return `${p} phút`;
  if (p < 1440) return `${Math.floor(p / 60)} giờ`;
  return `${Math.floor(p / 1440)} ngày`;
}

const MAU_KENH = { facebook: 'bg-[#1877f2]/10 text-[#1877f2]', zalo: 'bg-sky-100 text-sky-600' };
const NGUON_TEN = { facebook: 'Facebook', zalo: 'Zalo', nhap_tay: 'Nhập tay', web: 'Web' };

/** Nguồn marketing của thẻ: kênh + Trang / OA đã mang lead về (050). Dùng ở cột "Nguồn" của Danh sách. */
export function NguonLead({ b }) {
  const k = (b.kenh || [])[0];
  const trang = (b.trang || []).join(', ');
  if (!k && !b.nguon) return <span className="text-slate-400">—</span>;
  const Icon = k ? kenhCua(k).Icon : null;
  const ten = trang || NGUON_TEN[b.nguon] || b.nguon;
  return (
    <span className="inline-flex max-w-[200px] items-center gap-1.5" title={[k && kenhCua(k).ten, trang].filter(Boolean).join(' · ') || ten}>
      {Icon && <Icon className="size-3.5 shrink-0 text-slate-400" aria-hidden />}<span className="truncate">{ten}</span>
    </span>
  );
}

/** Biểu tượng kênh của lead (FB / Zalo), số tin khách chưa đọc nằm ở góc. */
function HuyHieuKenh({ kenh, chuaDoc }) {
  const { ten, Icon } = kenhCua(kenh[0]);
  const so = chuaDoc >= 99 ? '99+' : chuaDoc;
  return (
    <span className={clsx('relative flex size-8 shrink-0 items-center justify-center rounded-full', MAU_KENH[kenh[0]])}
      title={`${kenh.map((k) => kenhCua(k).ten).join(' + ')}${chuaDoc > 0 ? ` · ${so} tin chưa đọc` : ''}`}>
      <Icon className="size-4" aria-label={ten} />
      {kenh.length > 1 && <span className="absolute -bottom-0.5 -right-0.5 size-3 rounded-full bg-sky-500 ring-2 ring-white" aria-label="Có thêm Zalo" />}
      {chuaDoc > 0 && <span className="so absolute -right-1.5 -top-1.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-rose-500 px-1 text-[10px] font-bold text-white ring-2 ring-white">{so}</span>}
    </span>
  );
}

/** Thẻ bản ghi dùng chung cho Kanban / Hoạt động. Bố cục theo bản vẽ Stitch 01-kanban: kênh · MỚI · #số · ghim → tiêu đề → SĐT → Trang → nhãn → địa chỉ → giá trị → chân (hạn, bình luận, lúc, phụ trách).
 *  Có onLam (chỉ Kanban) thì thêm sửa giá trị nhanh + nút Chuyển giai đoạn / Bình luận khi rê chuột. */
export function TheBanGhi({ b, onMo, keo, kv, buoc, onChuyen, onLam, coSua, onGhim, sang, khac, cb, sx }) {
  const [moRa, setMoRa] = useState(null);   // 'gia' | 'buoc' | 'bl'
  const [nhap, setNhap] = useState('');
  const han = nhomHan(b.han_chot, b.han_gio);
  const mo = !b.ket_thuc_luc;
  const { ten, sdt: sdtTieuDe } = tachSdt(b.tieu_de);
  // 055: khách gắn thẻ — tên (khi khác tiêu đề), SĐT, địa chỉ; thẻ cũ không có thì dùng SĐT trong tiêu đề
  const khach = b.khach_ten && b.khach_ten.trim().toLowerCase() !== ten.trim().toLowerCase() ? b.khach_ten : null;
  const sdt = b.khach_sdt || sdtTieuDe;
  const diaChi = [b.dia_chi, kv].filter(Boolean).join(' · ');
  const moi = !b.ket_thuc_luc && ymd(new Date(b.tao_luc)) === homNay();
  const kenh = b.kenh || [];   // 046: thiếu (DB chưa áp) thì không hiện
  const mauHan = !mo ? 'bg-slate-100 text-slate-500' : han === 'qua_han' ? 'bg-rose-50 text-rose-700' : han === 'hom_nay' ? 'bg-amber-50 text-amber-700' : 'bg-slate-100 text-slate-600';
  const thaoTac = !!onLam && mo;
  const dong = () => { setMoRa(null); setNhap(''); };
  const luu = async (goi) => { if (await onLam(goi)) dong(); };
  return (
    <div id={`the-${b.id}`} draggable={!!keo && !moRa} onDragStart={keo ? (e) => { e.dataTransfer.setData('text/plain', b.id); keo(b.id); } : undefined}
      onDragEnd={keo ? () => keo(null) : undefined}
      className={clsx('group relative w-full rounded-xl border border-slate-200 bg-white p-4 text-left shadow-[0_1px_2px_rgba(15,23,42,.04)] transition hover:shadow-[0_6px_16px_-4px_rgba(15,23,42,.12)] has-[:focus-visible]:border-accent-600 has-[:focus-visible]:ring-1 has-[:focus-visible]:ring-accent-600',
        thaoTac ? 'hover:border-accent-600 hover:ring-1 hover:ring-accent-600' : 'hover:border-slate-300', cb?.tam_dung && 'border-rose-200 bg-rose-50/40', sang && '!border-amber-400 ring-2 ring-amber-300')}>
      {/* Stitch 2ab28f6f (docs/31): nhãn cảnh báo 505–506 lên ĐẦU thẻ, trước các nhãn khác */}
      <div className="mb-2.5 flex min-h-7 flex-wrap items-center gap-1.5">
        <NhanCanhBao x={cb} />
        {kenh.length > 0 && <HuyHieuKenh kenh={kenh} chuaDoc={b.tin_chua_doc || 0} />}
        {moi && <Nhan mau="lam">MỚI</Nhan>}
        {b.tu_crm && !b.tiep_nhan_luc && mo && <Nhan mau="vang"><Inbox className="size-3" aria-hidden />Chờ tiếp nhận</Nhan>}
        {b.cho_vat_tu > 0 && mo && <Nhan mau="lam">Chờ vật tư {b.cho_vat_tu}</Nhan>}
        {sx && sauNgayLap(b) && <span title={`Hạn thẻ ${ngayVN(b.han_chot)} sau ngày lắp ${ngayVN(b.ngay_lap)}`}><Nhan mau="do">Sau ngày lắp</Nhan></span>}
        {b.uu_tien === 'cao' && mo && <Flag className="size-3.5 shrink-0 text-rose-500" aria-label="Ưu tiên cao" />}
        <span className="so ml-auto text-[11px] text-slate-400" title={`Tạo ${gioNgayVN(b.tao_luc)}`}>#{b.so}</span>
        {onGhim && <NutGhim ghim={b.ghim} onClick={() => onGhim(b.id, !b.ghim)} className={clsx('relative z-10 -mr-1', !b.ghim && 'opacity-0 group-hover:opacity-100 focus-visible:opacity-100')} />}
      </div>
      {cb?.tam_dung && <p className="-mt-1 mb-2 text-[12px] text-rose-700">Không chuyển cột, không thêm vật tư — hỏi Sale mở lại lệnh</p>}
      <DangTuongTac ds={khac} className="-mt-1 mb-2" />
      {/* nút mở trải lớp ::after phủ cả thẻ; các nút khác nằm z-10 bên trên */}
      <button type="button" onClick={() => onMo(b.id)} title={b.tieu_de}
        className="line-clamp-2 w-full text-left text-[15px] font-semibold leading-5 text-slate-900 outline-none after:absolute after:inset-0 after:rounded-xl">{ten}</button>
      {(khach || sdt) && <p className="so mt-1 truncate text-[13px] text-slate-600">
        {khach}{khach && sdt && ' · '}
        {sdt && <a href={`tel:${sdt.replace(/[ .]/g, '')}`} className="relative z-10 hover:text-accent-700 hover:underline" title="Gọi khách">{sdt}</a>}</p>}
      {b.trang?.length > 0
        ? <p className="mt-1.5 truncate text-[11px] font-medium uppercase tracking-wide text-slate-400" title={`Lead từ ${b.trang.join(', ')}`}>{b.trang.join(', ')}</p>
        : b.nguon && <p className="mt-1.5 truncate text-[11px] font-medium uppercase tracking-wide text-slate-400">{NGUON_TEN[b.nguon] || b.nguon}</p>}
      {b.nhan?.length > 0 && <div className="mt-2 flex flex-wrap gap-1" aria-label="Nhãn">
        {b.nhan.map((n) => <Nhan key={n.id} mau={n.mau}>{n.ten}</Nhan>)}</div>}
      {diaChi && <p className="mt-1.5 flex min-w-0 items-center gap-1.5 text-[12px] text-slate-500" title={diaChi}>
        <MapPin className="size-3.5 shrink-0 text-slate-400" aria-hidden /><span className="truncate">{diaChi}</span></p>}
      {(b.ngay_lap || b.ngay_giao) && <p className="so mt-1.5 flex items-center gap-1.5 text-[12px] text-slate-600"><Truck className="size-3.5 shrink-0 text-slate-400" aria-hidden />
        {[b.ngay_giao && `Giao ${ngayVN(b.ngay_giao)}`, b.ngay_lap && `Lắp ${ngayVN(b.ngay_lap)}`].filter(Boolean).join(' · ')}</p>}
      {/* 260: tiến độ thẻ Sản xuất = việc đã xong / tổng việc (không theo vị trí cột) */}
      {b.viec?.[1] > 0 && (
        <div className="mt-2 flex items-center gap-2" title={`${b.viec[0]}/${b.viec[1]} việc xong`}>
          <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-slate-100"><span className="block h-full rounded-full bg-emerald-500" style={{ width: `${Math.round((100 * b.viec[0]) / b.viec[1])}%` }} /></span>
          <span className="so shrink-0 text-[11px] font-semibold text-slate-500">{Math.round((100 * b.viec[0]) / b.viec[1])}%</span>
        </div>)}
      {b.xem_tien && (moRa === 'gia'
        ? <form className="relative z-10 mt-3" onSubmit={(e) => { e.preventDefault(); luu(() => api.patch(`/ban-ghi/${b.id}`, { gia_tri: nhap ? Number(nhap) : null })); }}>
            <input autoFocus inputMode="numeric" value={nhap ? Number(nhap).toLocaleString('vi-VN') : ''} onChange={(e) => setNhap(e.target.value.replace(/\D/g, '').slice(0, 15))}
              onKeyDown={(e) => e.key === 'Escape' && dong()} onBlur={dong} placeholder="Giá trị (đ) — Enter lưu, Esc huỷ" className="o-nhap so !h-9 text-[13px]" aria-label="Giá trị thẻ" />
          </form>
        : <div className="mt-3 flex items-center">
            {b.gia_tri != null
              ? <span className="so text-[17px] font-bold text-slate-900">{Number(b.gia_tri).toLocaleString('vi-VN')} đ</span>
              : <span className="text-[13px] italic text-slate-400">Chưa định giá</span>}
            {thaoTac && coSua && <button type="button" onClick={() => { setNhap(b.gia_tri != null ? String(b.gia_tri) : ''); setMoRa('gia'); }}
              className="relative z-10 ml-1 flex size-7 items-center justify-center rounded-md text-slate-400 opacity-0 transition hover:bg-slate-100 hover:text-accent-700 focus-visible:opacity-100 group-hover:opacity-100"
              aria-label="Sửa giá trị" title="Sửa giá trị"><Pencil className="size-3.5" aria-hidden /></button>}
          </div>)}
      <div className="mt-3 flex items-center gap-2.5 border-t border-slate-100 pt-3 text-[12px] text-slate-500">
        {b.han_chot && <span className={clsx('so inline-flex shrink-0 items-center gap-1 rounded-md px-1.5 py-0.5 font-medium', mauHan)} title="Hạn chót">
          <CalendarClock className="size-3.5" aria-hidden />{mo && han === 'hom_nay' ? `Hôm nay${b.han_gio ? ` ${b.han_gio}` : ''}` : chuHanThe(b.han_chot, b.han_gio, true)}</span>}
        <span className="so inline-flex shrink-0 items-center gap-1" title="Bình luận"><MessageSquare className="size-3.5 text-slate-400" aria-hidden />{b.so_binh_luan || 0}</span>
        <span className="so inline-flex min-w-0 items-center gap-1" title={b.tin_cuoi_khach ? `Khách nhắn lần cuối ${gioNgayVN(b.tin_cuoi_khach)}` : `Cập nhật ${ngayCuaLuc(b.cap_nhat_luc)}`}>
          {b.tin_cuoi_khach ? <MessagesSquare className="size-3.5 shrink-0 text-slate-400" aria-hidden /> : <Clock className="size-3.5 shrink-0 text-slate-400" aria-hidden />}
          <span className="truncate">{truoc(b.tin_cuoi_khach || b.cap_nhat_luc)}</span></span>
        {/* bản vẽ 01: phụ trách chỉ còn avatar ở góc phải chân thẻ; tên ở tooltip */}
        <span className="ml-auto shrink-0" title={b.phu_trach ? `Phụ trách: ${b.phu_trach}` : 'Chưa giao'} role="img" aria-label={b.phu_trach ? `Phụ trách: ${b.phu_trach}` : 'Chưa giao'}>
          {b.phu_trach
            ? <ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" />
            : <span className="flex size-6 items-center justify-center rounded-full border border-dashed border-amber-400 text-amber-500"><UserPlus className="size-3.5" aria-hidden /></span>}
        </span>
      </div>
      {/* rê chuột / tab tới: hai thao tác nhanh phủ lên chân thẻ. Màn cảm ứng (không rê chuột, không kéo thả được): luôn hiện, nằm dưới chân thẻ, nút cao 44 px */}
      {thaoTac && !moRa && (
        <div className="pointer-events-none absolute inset-x-px bottom-px z-10 flex items-center justify-between gap-2 rounded-b-xl border-t border-slate-100 bg-white px-4 pb-3 pt-2.5 opacity-0 transition group-hover:pointer-events-auto group-hover:opacity-100 group-focus-within:pointer-events-auto group-focus-within:opacity-100 pointer-coarse:pointer-events-auto pointer-coarse:relative pointer-coarse:inset-auto pointer-coarse:mt-3 pointer-coarse:px-0 pointer-coarse:pb-0 pointer-coarse:opacity-100">
          <button type="button" onClick={() => setMoRa('buoc')} className="flex h-8 items-center gap-1.5 whitespace-nowrap rounded-lg bg-accent-600 px-2.5 text-[12px] font-semibold text-white hover:bg-accent-700 pointer-coarse:h-11 pointer-coarse:flex-1 pointer-coarse:justify-center pointer-coarse:text-[13px]">
            <span className="pointer-coarse:hidden">Chuyển giai đoạn</span><span className="hidden pointer-coarse:inline">Chuyển sang…</span><ArrowRight className="size-3.5" aria-hidden /></button>
          <button type="button" onClick={() => setMoRa('bl')} className="flex h-8 items-center gap-1.5 whitespace-nowrap rounded-lg border border-slate-300 px-2.5 text-[12px] font-semibold text-slate-700 hover:bg-slate-50 pointer-coarse:h-11 pointer-coarse:text-[13px]">
            <MessageSquare className="size-3.5" aria-hidden />Bình luận</button>
        </div>
      )}
      {moRa === 'buoc' && (
        <div className="relative z-10 mt-2.5 space-y-1 border-t border-slate-100 pt-2.5" onKeyDown={(e) => e.key === 'Escape' && dong()}>
          <div className="flex items-center text-[11px] font-semibold uppercase tracking-wide text-slate-400">Chuyển sang
            <button type="button" onClick={dong} className="ml-auto rounded p-0.5 hover:bg-slate-100" aria-label="Đóng"><X className="size-3.5" aria-hidden /></button></div>
          {buoc.filter((g) => g.id !== b.buoc_id).map((g, i) => (
            <button key={g.id} type="button" autoFocus={i === 0} onClick={() => { dong(); onChuyen(b.id, g.id); }}
              className="flex w-full items-center gap-2 rounded-lg px-2 py-1.5 text-left text-[12.5px] text-slate-700 hover:bg-slate-100 focus-visible:bg-slate-100 focus-visible:outline-none pointer-coarse:min-h-11 pointer-coarse:text-[14px]">
              <span className={clsx('size-2 shrink-0 rounded-full', !mauGd(g) && (g.loai === 'thang' ? 'bg-emerald-500' : g.loai === 'huy' ? 'bg-rose-500' : 'bg-accent-600'))}
                style={mauGd(g) ? { backgroundColor: mauGd(g) } : undefined} aria-hidden />{g.ten}</button>
          ))}
        </div>
      )}
      {moRa === 'bl' && (
        <form className="relative z-10 mt-2.5 border-t border-slate-100 pt-2.5" onSubmit={(e) => { e.preventDefault(); if (nhap.trim()) luu(() => api.post(`/ban-ghi/${b.id}/binh-luan`, { noi_dung: nhap.trim() })); }}>
          <textarea autoFocus rows={2} maxLength={5000} value={nhap} onChange={(e) => setNhap(e.target.value)} placeholder="Viết bình luận — Enter gửi, Esc huỷ"
            onKeyDown={(e) => { if (e.key === 'Escape') dong(); else if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); e.currentTarget.form.requestSubmit(); } }}
            className="o-nhap !h-auto resize-none py-2 text-[13px]" aria-label="Bình luận nhanh" />
        </form>
      )}
    </div>
  );
}

/** Ghim thẻ (080): riêng từng người; thẻ ghim nằm đầu cột Kanban và đầu Danh sách. */
export function NutGhim({ ghim, onClick, className }) {
  return (
    <button type="button" onClick={(e) => { e.stopPropagation(); onClick(); }} aria-pressed={!!ghim} aria-label={ghim ? 'Bỏ ghim' : 'Ghim lên đầu'} title={ghim ? 'Bỏ ghim' : 'Ghim lên đầu'}
      className={clsx('flex size-6 items-center justify-center rounded-md transition hover:bg-slate-100', ghim ? 'text-accent-600' : 'text-slate-400 hover:text-accent-700', className)}>
      <Pin className={clsx('size-3.5', ghim && 'fill-current')} aria-hidden /></button>
  );
}

function TaoNhanh({ onTao }) {
  const [mo, setMo] = useState(false);
  const [t, setT] = useState('');
  if (!mo) return <button onClick={() => setMo(true)} className="flex w-full items-center justify-center gap-1.5 rounded-xl border border-dashed border-slate-300 py-2 text-[12.5px] font-medium text-slate-500 transition hover:border-accent-400 hover:bg-white hover:text-accent-700"><Plus className="size-4" aria-hidden />Tạo nhanh</button>;
  return (
    <form onSubmit={async (e) => { e.preventDefault(); if (t.trim() && await onTao(t.trim())) { setT(''); setMo(false); } }} className="space-y-1.5">
      <input autoFocus value={t} onChange={(e) => setT(e.target.value)} onKeyDown={(e) => e.key === 'Escape' && setMo(false)} maxLength={300}
        placeholder="Tiêu đề, Enter để tạo" className="o-nhap !h-9 text-[13px]" aria-label="Tiêu đề bản ghi mới" />
    </form>
  );
}

/** Hai mũi tên mép bảng (như QLCV1): rê chuột vào mép thì cuộn ngang, càng giữ càng nhanh; bấm thì nhích một cột.
 *  Kéo thẻ qua mép cũng cuộn. Mũi tên dính giữa màn hình khi cột dài, ẩn khi đã tới đầu / cuối. */
function MuiTenCuon({ cuonRef }) {
  const [coThe, setCoThe] = useState({ trai: false, phai: false });
  const chay = useRef({ huong: 0, luc: 0, raf: 0 });
  useEffect(() => {
    const el = cuonRef.current;
    if (!el) return undefined;
    const do_ = () => setCoThe({ trai: el.scrollLeft > 1, phai: el.scrollLeft < el.scrollWidth - el.clientWidth - 1 });
    do_();
    el.addEventListener('scroll', do_, { passive: true });
    const ro = new ResizeObserver(do_); ro.observe(el);
    if (el.firstElementChild) ro.observe(el.firstElementChild);
    return () => { el.removeEventListener('scroll', do_); ro.disconnect(); cancelAnimationFrame(chay.current.raf); };
  }, [cuonRef]);
  const dung = () => { cancelAnimationFrame(chay.current.raf); chay.current.huong = 0; };
  const bat = (huong) => {
    const c = chay.current;
    if (c.huong === huong) return;
    dung(); c.huong = huong; c.luc = performance.now();
    const giam = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    const buoc = () => {
      const el = cuonRef.current;
      if (!el || !c.huong) return;
      const r = giam ? 1 : Math.min(1, (performance.now() - c.luc) / 900) ** 2;   // tăng tốc dần trong 0,9 giây
      const truoc = el.scrollLeft;
      el.scrollLeft += c.huong * (3 + r * 9);
      if (el.scrollLeft !== truoc) c.raf = requestAnimationFrame(buoc); else c.huong = 0;
    };
    c.raf = requestAnimationFrame(buoc);
  };
  const nut = (huong, hien, Icon, nhan) => hien && (
    <button type="button" aria-label={nhan} title={nhan}
      onClick={() => cuonRef.current?.scrollBy({ left: huong * 312, behavior: 'smooth' })}
      onMouseEnter={() => bat(huong)} onMouseLeave={dung} onDragEnter={() => bat(huong)} onDragOver={(e) => { e.preventDefault(); bat(huong); }}
      // kéo từ mép vào hình tròn mũi tên cũng phát dragleave — chỉ dừng khi ra hẳn khỏi vùng mép
      onDragLeave={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) dung(); }} onDrop={dung}
      className={clsx('group absolute bottom-3 top-0 z-20 hidden w-16 flex-col items-center sm:flex', huong < 0 ? 'left-0' : 'right-0')}>
      <span className={clsx('sticky top-1/2 -mt-7 flex size-14 items-center justify-center rounded-full bg-white/90 text-slate-500 opacity-60 shadow-md ring-1 ring-slate-200 transition',
        'group-hover:scale-110 group-hover:bg-white group-hover:text-slate-800 group-hover:opacity-100 group-focus-visible:opacity-100')}>
        <Icon className="size-9" strokeWidth={2.5} aria-hidden /></span>
    </button>);
  return <>{nut(-1, coThe.trai, ChevronLeft, 'Cuộn sang trái')}{nut(1, coThe.phai, ChevronRight, 'Cuộn sang phải')}</>;
}

/** canhBao (505–506): thẻ Sản xuất / Lắp đặt — tải nhãn "Tạm dừng" / "Chưa qua cổng". */
export default function Kanban({ buoc, ds, hienKetThuc, onMo, onChuyen, onTao, coTao, khuVuc, onLam, coSua, onGhim, tim, khac, onKeo, canhBao, sx }) {
  const cb = useCanhBao(ds.map((b) => b.id), canhBao);
  const [keo, setKeo_] = useState(null);
  const setKeo = (id) => { setKeo_(id); onKeo?.(id); };   // 283: báo người khác "đang kéo"
  const [tren, setTren] = useState(null);
  const cuonRef = useRef(null);
  const cot = buoc.filter((b) => hienKetThuc || !ketThuc(b));
  // đang tìm: thẻ khớp đầu tiên (cột trái nhất, trên cùng) được cuộn tới và tô sáng
  const dau = tim ? cot.map((g) => ds.find((b) => b.buoc_id === g.id)).find(Boolean)?.id : null;
  useEffect(() => {
    if (!dau) return;
    const giam = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    document.getElementById(`the-${dau}`)?.scrollIntoView({ block: 'nearest', inline: 'nearest', behavior: giam ? 'auto' : 'smooth' });
  }, [dau, tim]);
  const cuoi = buoc.filter(ketThuc);
  const tha = (buocId) => (e) => { e.preventDefault(); const id = e.dataTransfer.getData('text/plain'); setTren(null); setKeo(null); if (id) onChuyen(id, buocId); };
  const vung = (buocId) => ({ onDragOver: (e) => { e.preventDefault(); setTren(buocId); }, onDragLeave: () => setTren(null), onDrop: tha(buocId) });

  return (
    <div className="relative">
      {/* điện thoại: mỗi cột gần đủ màn, vuốt ngang dừng đúng cột (bản vẽ m1) */}
      <MuiTenCuon cuonRef={cuonRef} />
      <div ref={cuonRef} className="hien-dan flex snap-x snap-mandatory gap-3 overflow-x-auto pb-3 sm:snap-none">
        {cot.map((g, i) => {
          const dsCot = ds.filter((b) => b.buoc_id === g.id);
          const tong = dsCot.reduce((a, b) => a + Number(b.gia_tri || 0), 0);
          return (
            <section key={g.id} {...vung(g.id)} aria-label={`Giai đoạn ${g.ten}`}
              className={clsx('flex w-[85vw] max-w-[300px] shrink-0 snap-start flex-col rounded-2xl border border-slate-200/80 bg-slate-50 p-2.5 transition sm:w-[300px]',
                tren === g.id && 'border-accent-600/40 bg-accent-50 ring-2 ring-accent-600/40')}
              style={mauGd(g) ? { borderTop: `4px solid ${mauGd(g)}` } : undefined}>
              <header className="mb-2.5 border-b border-slate-200/80 px-1.5 pb-2.5 pt-1">
                <div className="flex items-center gap-2">
                  <span className={clsx('size-2.5 shrink-0 rounded-full', !mauGd(g) && (g.loai === 'thang' ? 'bg-emerald-500' : g.loai === 'huy' ? 'bg-rose-500' : 'bg-accent-600'))}
                    style={mauGd(g) ? { backgroundColor: mauGd(g) } : undefined} aria-hidden />
                  <h3 className="min-w-0 truncate text-[15px] font-semibold text-slate-900">{g.ten}</h3>
                  <span className="so shrink-0 rounded-full bg-slate-200/70 px-2 py-px text-[12px] font-semibold text-slate-600">{dsCot.length}</span>
                  <span className="flex-1" />
                  {g.chuyen_sang && <span className="shrink-0 rounded-md bg-accent-50 px-1.5 py-0.5 text-[11px] font-semibold text-accent-700"
                    title={`Thẻ tới cột này tự sang ${TEN_PIPELINE[g.chuyen_sang]}`}>→ {TEN_PIPELINE[g.chuyen_sang]}</span>}                </div>
                {g.chuyen_sang && <p className="mt-1 pl-4 text-[12px] italic text-slate-500">Thẻ thả vào đây tự sang pipeline {TEN_PIPELINE[g.chuyen_sang]}</p>}
                <p className="so mt-1 pl-4 text-[13px] text-slate-500">{tong > 0 ? `${tong.toLocaleString('vi-VN')} đ` : ' '}</p>
              </header>
              {i === 0 && coTao && !ketThuc(g) && <div className="mb-2"><TaoNhanh onTao={(t) => onTao(t, g.id)} /></div>}
              <div className="flex min-h-[80px] flex-1 flex-col gap-2">
                {dsCot.map((b) => <TheBanGhi key={b.id} b={b} onMo={onMo} keo={setKeo} kv={khuVuc?.[b.khu_vuc_id]}
                  buoc={buoc} onChuyen={onChuyen} onLam={onLam} coSua={coSua} onGhim={onGhim} sang={b.id === dau} khac={khac?.[b.id]} cb={cb[b.id]} sx={sx} />)}
                {!dsCot.length && <p className="rounded-xl border border-dashed border-slate-300/80 py-8 text-center text-[12px] text-slate-400"><span className="pointer-coarse:hidden">Thả thẻ vào đây</span><span className="hidden pointer-coarse:inline">Chưa có thẻ</span></p>}
              </div>
            </section>
          );
        })}
      </div>
      {/* đang kéo: hiện vùng thả cho giai đoạn kết thúc (giống Bitrix) */}
      {keo && !hienKetThuc && (
        <div className="sticky bottom-3 z-10 mt-2 grid grid-cols-2 gap-3">
          {cuoi.map((g) => (
            <div key={g.id} {...vung(g.id)} className={clsx('flex h-16 items-center justify-center gap-2 rounded-xl border-2 border-dashed text-[14px] font-bold shadow-lg backdrop-blur',
              g.loai === 'thang' ? 'border-emerald-400 bg-emerald-50/95 text-emerald-700' : 'border-rose-300 bg-rose-50/95 text-rose-700',
              tren === g.id && 'scale-[1.02] ring-4 ring-current/20')}>
              {g.loai === 'thang' ? <CheckCircle2 className="size-5" aria-hidden /> : <XCircle className="size-5" aria-hidden />}{g.ten}
              {g.chuyen_sang && <span className="text-[12px] font-semibold opacity-80">→ {TEN_PIPELINE[g.chuyen_sang]}</span>}
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
