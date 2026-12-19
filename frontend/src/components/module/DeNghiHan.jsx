/** 415 (3.5): đề nghị đổi hạn có duyệt, hai chiều.
 *  NutDeNghiHan — ở thẻ Sản xuất / Lắp đặt. Sale của deal (trang dự án): đề nghị chủ thẻ đổi hạn thẻ đó. Xưởng / đội lắp (chi tiết thẻ của mình):
 *    xin Sale dời ngày lắp của deal. Máy tự hiểu theo người bấm; đề nghị chỉ mang tên thẻ, ngày, lý do, bên gây trễ.
 *  DeNghiHanCho — mục "Đề nghị đổi hạn chờ bạn duyệt" trong chuông: duyệt (dời ngày lắp thì xem trước ảnh hưởng) / từ chối kèm lý do. */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { CalendarClock, Check, Factory, Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';
import ONgay from '../ONgay';
import HopGiaHan from './HopGiaHan';
import { XemTruocNgayLap } from './XemTruocNgayLap';
import { useHoiLyDo } from './HopLyDo';

const BEN = { khach: 'khách', noi_bo: 'nội bộ', ben_thu_ba: 'bên thứ ba' };
/** Tên một loại đề nghị (415: han_chot, ngay_lap · 612: ngay_xong = xếp lại ngày xưởng xong). */
export const TEN_DE_NGHI = { ngay_lap: 'Dời ngày lắp', ngay_xong: 'Xếp lại ngày xong', han_chot: 'Đổi hạn' };
export const tenDeNghi = (loai) => TEN_DE_NGHI[loai] || 'Đổi hạn';

/** 612 (docs/36 D1): Sale (PM) đề nghị xưởng xếp lại ngày xong của lệnh Sản xuất — xưởng duyệt ở chuông thì ngày đổi, có lý do trong nhật ký. */
export function NutXepLenh({ id, ten, nho }) {
  const [mo, setMo] = useState(false);
  const [xong, setXong] = useState(false);
  const [ngay, setNgay] = useState('');
  const [ly, setLy] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const gui = async () => {
    setDang(true); setLoi('');
    try { await api.post('/han/de-nghi-xep-lenh', { ban_ghi_id: id, ngay, ly_do: ly.trim() }); setXong(true); setMo(false); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  return <>
    <button type="button" onClick={() => setMo(true)} title={`Đề nghị xưởng xếp lại ngày xong của ${ten} — xưởng duyệt thì ngày đổi`}
      className={nho ? 'cham-rong relative flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline' : 'nut nut-phu !h-9 shrink-0 text-[13px]'}>
      <Factory className="size-3.5" aria-hidden />{xong ? 'Đã gửi đề nghị xếp lệnh' : 'Đề nghị xếp lại lệnh'}</button>
    {mo && (
      <HopThoai tieuDe="Đề nghị xếp lại lệnh xưởng" moTa={ten} dong={() => setMo(false)}
        chan={<><button type="button" onClick={() => setMo(false)} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={gui} disabled={!ngay || ly.trim().length < 3 || dang} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Gửi đề nghị</button></>}>
        <p className="text-[13px] text-slate-600">Gửi phụ trách {ten} ở xưởng. Xưởng duyệt thì ngày xưởng dự kiến xong đổi, lý do vào nhật ký thẻ; bạn được báo kết quả.
          Ngày xong không được sau ngày lấy hàng / ngày lắp — muốn muộn hơn thì dời ngày lắp ở deal trước.</p>
        <label className="mt-3 block"><span className="nhan-truong">Ngày xưởng xong mới *</span>
          <ONgay value={ngay} min={homNay()} onChange={(e) => setNgay(e.target.value)} className="o-nhap" aria-label="Ngày xưởng xong mới" /></label>
        <label className="mt-3 block"><span className="nhan-truong">Lý do *</span>
          <textarea value={ly} maxLength={500} rows={3} onChange={(e) => setLy(e.target.value)} className="o-nhap" placeholder="Ví dụ: khách xin lấy hàng sớm 2 ngày" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>)}
  </>;
}

/** Hộp gửi đề nghị (dùng ở NutDeNghiHan và bảng điều phối khi kéo thẻ "Lắp" sang ngày khác — moiDau = ngày đã kéo tới). */
export function HopDeNghiHan({ id, ten, cu, ngayLap, moiDau = '', dong, xong }) {
  const [moi, setMoi] = useState(moiDau);
  const chu = ngayLap ? 'Xin dời ngày lắp' : 'Đề nghị đổi hạn';
  return (
    <HopGiaHan cu={cu} moi={moi || cu} tieuDe={chu} nut="Gửi đề nghị" chan={!moi || moi === cu} dong={dong}
      luu={async (x) => {
        try { await api.post('/han/de-nghi', { ban_ghi_id: id, han_moi: moi, ...x }); } catch (e) { return loiCua(e); }
        xong(); return '';
      }}>
      <p className="text-[13px] text-slate-600">{ngayLap ? `Gửi Sale phụ trách deal của ${ten}. Sale duyệt thì ngày lắp đổi cả chuỗi, xưởng và đội lắp được báo.`
        : `Gửi phụ trách ${ten}. Họ duyệt thì hạn đổi, có lý do trong nhật ký thẻ; bạn được báo kết quả.`}</p>
      <label className="block"><span className="nhan-truong">{ngayLap ? 'Ngày lắp mới *' : 'Hạn mới *'}</span>
        <ONgay value={moi} min={homNay()} onChange={(e) => setMoi(e.target.value)} className="o-nhap" aria-label={ngayLap ? 'Ngày lắp mới' : 'Hạn mới'} /></label>
    </HopGiaHan>
  );
}

export function NutDeNghiHan({ id, ten, cu, ngayLap, nho }) {
  const [mo, setMo] = useState(false);
  const [xong, setXong] = useState(false);
  return <>
    <button type="button" onClick={() => setMo(true)} title={ngayLap ? `Xin Sale dời ngày lắp của deal (${ten})` : `Đề nghị phụ trách ${ten} đổi hạn — họ duyệt thì hạn đổi`}
      className={nho ? 'cham-rong relative flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline' : 'nut nut-phu !h-9 shrink-0 text-[13px]'}>
      <CalendarClock className="size-3.5" aria-hidden />{xong ? 'Đã gửi đề nghị' : ngayLap ? 'Xin dời ngày lắp' : 'Đề nghị đổi hạn'}</button>
    {mo && <HopDeNghiHan id={id} ten={ten} cu={cu} ngayLap={ngayLap} dong={() => setMo(false)} xong={() => { setXong(true); setMo(false); }} />}
  </>;
}

// G3: chuông chung và chuông dự án cùng hỏi "đề nghị chờ tôi duyệt" một lúc → dùng chung một lệnh gọi đang chạy
let dangDn = null;
export const taiDeNghiCho = () => (dangDn ||= api.get('/han/de-nghi').then((r) => r.data || []).finally(() => { dangDn = null; }));

export function DeNghiHanCho({ ds, tai, dong }) {
  const [xem, setXem] = useState(null);   // đề nghị đang xem trước khi đồng ý (ngày cũ → mới; dời ngày lắp thì thêm ảnh hưởng)
  const [hoiLyDo, hopLyDo] = useHoiLyDo();
  const [khoa, setKhoa] = useState(false);
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const duyet = async (r, dongY) => {
    const tra = dongY ? undefined : await hoiLyDo(`Từ chối đề nghị "${r.ten_the}"`, true,
      { moTa: `${r.han_cu ? ngayVN(r.han_cu) : 'chưa có'} → ${ngayVN(r.han_moi)} · ${r.nguoi_gui}: ${r.ly_do}`, nut: 'Từ chối' });
    if (!dongY && !tra) return;
    setDang(true); setLoi('');
    try { await api.post(`/han/de-nghi/${r.id}`, { dong_y: dongY, ...(tra && { tra_loi: tra }) }); setXem(null); await tai(); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  if (!ds.length) return null;
  return (
    <section className="border-b border-slate-200">
      <h3 className="flex items-center gap-1.5 bg-amber-50 px-4 py-2 text-[12px] font-bold uppercase tracking-wide text-amber-800">
        <CalendarClock className="size-3.5" aria-hidden />Đề nghị đổi hạn chờ bạn duyệt ({ds.length})</h3>
      {loi && <p role="alert" className="px-4 pt-2 text-[12.5px] text-red-700">{loi}</p>}
      <ul className="max-h-60 divide-y divide-slate-100 overflow-y-auto">
        {ds.map((r) => (
          <li key={r.id} className="px-4 py-2.5 text-[13px]">
            <Link to={`/modules/${r.module_ma}?record=${r.ban_ghi_id}`} onClick={dong} className="block hover:text-accent-700">
              <span className="block truncate font-semibold">{tenDeNghi(r.loai)} · {r.ten_the}</span>
              <span className="so block text-xs text-slate-600">{r.han_cu ? ngayVN(r.han_cu) : 'chưa có'} → {ngayVN(r.han_moi)}{r.ben_tre && ` · ${BEN[r.ben_tre]}`}</span>
              <span className="block text-xs text-slate-500">{r.nguoi_gui}: {r.ly_do}</span>
            </Link>
            <div className="mt-1.5 flex gap-2">
              <button onClick={() => { setKhoa(false); setXem(r); }} disabled={dang} data-huong-dan="duyet-de-nghi-han"
                className="nut nut-chinh !h-7 !px-2.5 text-[12px]"><Check className="size-3.5" aria-hidden />Xem & duyệt</button>
              <button onClick={() => duyet(r, false)} disabled={dang} className="nut nut-huy !h-7 !px-2.5 text-[12px]"><X className="size-3.5" aria-hidden />Từ chối</button>
            </div>
          </li>))}
      </ul>
      {xem && (
        <HopThoai tieuDe={`Duyệt ${tenDeNghi(xem.loai).toLowerCase()}`} moTa={`${xem.ten_the}: ${xem.han_cu ? ngayVN(xem.han_cu) : 'chưa có'} → ${ngayVN(xem.han_moi)} — ${xem.nguoi_gui}: ${xem.ly_do}`} dong={() => setXem(null)}
          chan={<><button onClick={() => setXem(null)} className="nut nut-phu">Thôi</button>
            <button onClick={() => duyet(xem, true)} disabled={dang || khoa} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{xem.loai === 'ngay_lap' ? 'Đồng ý dời' : xem.loai === 'ngay_xong' ? 'Đồng ý xếp lại' : 'Đồng ý đổi hạn'}</button></>}>
          {xem.loai === 'ngay_lap' ? <XemTruocNgayLap deal={xem.ban_ghi_id} moi={xem.han_moi} coLoi={setKhoa} />
            : <p className="so text-[14px]">{xem.loai === 'ngay_xong' ? 'Ngày xưởng dự kiến xong:' : 'Hạn của thẻ:'} <b>{xem.han_cu ? ngayVN(xem.han_cu) : 'chưa có'}</b> → <b className="text-accent-700">{ngayVN(xem.han_moi)}</b>{xem.ben_tre && <span className="text-slate-500"> · bên gây trễ: {BEN[xem.ben_tre]}</span>}</p>}
          {loi && <p role="alert" className="mt-2 text-[12.5px] text-red-700">{loi}</p>}
        </HopThoai>)}
      {hopLyDo}
    </section>
  );
}
