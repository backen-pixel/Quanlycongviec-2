/** 415 (3.5): đề nghị đổi hạn có duyệt, hai chiều.
 *  NutDeNghiHan — ở thẻ Sản xuất / Lắp đặt. Sale của deal (trang dự án): đề nghị chủ thẻ đổi hạn thẻ đó. Xưởng / đội lắp (chi tiết thẻ của mình):
 *    xin Sale dời ngày lắp của deal. Máy tự hiểu theo người bấm; đề nghị chỉ mang tên thẻ, ngày, lý do, bên gây trễ.
 *  DeNghiHanCho — mục "Đề nghị đổi hạn chờ bạn duyệt" trong chuông: duyệt (dời ngày lắp thì xem trước ảnh hưởng) / từ chối kèm lý do. */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { CalendarClock, Check, Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { HopThoai } from '../HuyHieu';
import ONgay from '../ONgay';
import HopGiaHan from './HopGiaHan';
import { XemTruocNgayLap } from './XemTruocNgayLap';

const BEN = { khach: 'khách', noi_bo: 'nội bộ', ben_thu_ba: 'bên thứ ba' };

export function NutDeNghiHan({ id, ten, cu, ngayLap, nho }) {
  const [mo, setMo] = useState(false);
  const [moi, setMoi] = useState('');
  const [xong, setXong] = useState(false);
  const chu = ngayLap ? 'Xin dời ngày lắp' : 'Đề nghị đổi hạn';
  return <>
    <button type="button" onClick={() => { setMoi(''); setMo(true); }} title={ngayLap ? `Xin Sale dời ngày lắp của deal (${ten})` : `Đề nghị phụ trách ${ten} đổi hạn — họ duyệt thì hạn đổi`}
      className={nho ? 'flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline' : 'nut nut-phu !h-9 shrink-0 text-[13px]'}>
      <CalendarClock className="size-3.5" aria-hidden />{xong ? 'Đã gửi đề nghị' : chu}</button>
    {mo && (
      <HopGiaHan cu={cu} moi={moi || cu} tieuDe={chu} nut="Gửi đề nghị" chan={!moi || moi === cu} dong={() => setMo(false)}
        luu={async (x) => {
          try { await api.post('/han/de-nghi', { ban_ghi_id: id, han_moi: moi, ...x }); } catch (e) { return loiCua(e); }
          setXong(true); setMo(false); return '';
        }}>
        <p className="text-[13px] text-slate-600">{ngayLap ? `Gửi Sale phụ trách deal của ${ten}. Sale duyệt thì ngày lắp đổi cả chuỗi, xưởng và đội lắp được báo.`
          : `Gửi phụ trách ${ten}. Họ duyệt thì hạn đổi, có lý do trong nhật ký thẻ; bạn được báo kết quả.`}</p>
        <label className="block"><span className="nhan-truong">{ngayLap ? 'Ngày lắp mới *' : 'Hạn mới *'}</span>
          <ONgay value={moi} min={homNay()} onChange={(e) => setMoi(e.target.value)} className="o-nhap" aria-label={ngayLap ? 'Ngày lắp mới' : 'Hạn mới'} /></label>
      </HopGiaHan>)}
  </>;
}

export function DeNghiHanCho({ ds, tai, dong }) {
  const [xem, setXem] = useState(null);   // đề nghị dời ngày lắp đang xem trước
  const [khoa, setKhoa] = useState(false);
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const duyet = async (r, dongY) => {
    const tra = dongY ? undefined : window.prompt(`Lý do từ chối đề nghị "${r.ten_the}":`)?.trim();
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
              <span className="block truncate font-semibold">{r.loai === 'ngay_lap' ? 'Dời ngày lắp' : 'Đổi hạn'} · {r.ten_the}</span>
              <span className="so block text-xs text-slate-600">{r.han_cu ? ngayVN(r.han_cu) : 'chưa có'} → {ngayVN(r.han_moi)}{r.ben_tre && ` · ${BEN[r.ben_tre]}`}</span>
              <span className="block text-xs text-slate-500">{r.nguoi_gui}: {r.ly_do}</span>
            </Link>
            <div className="mt-1.5 flex gap-2">
              <button onClick={() => (r.loai === 'ngay_lap' ? setXem(r) : duyet(r, true))} disabled={dang} data-huong-dan="duyet-de-nghi-han"
                className="nut nut-chinh !h-7 !px-2.5 text-[12px]"><Check className="size-3.5" aria-hidden />{r.loai === 'ngay_lap' ? 'Xem & duyệt' : 'Đồng ý'}</button>
              <button onClick={() => duyet(r, false)} disabled={dang} className="nut nut-huy !h-7 !px-2.5 text-[12px]"><X className="size-3.5" aria-hidden />Từ chối</button>
            </div>
          </li>))}
      </ul>
      {xem && (
        <HopThoai tieuDe="Duyệt dời ngày lắp" moTa={`${xem.ten_the}: ${ngayVN(xem.han_cu)} → ${ngayVN(xem.han_moi)} — ${xem.nguoi_gui}: ${xem.ly_do}`} dong={() => setXem(null)}
          chan={<><button onClick={() => setXem(null)} className="nut nut-phu">Thôi</button>
            <button onClick={() => duyet(xem, true)} disabled={dang || khoa} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Đồng ý dời</button></>}>
          <XemTruocNgayLap deal={xem.ban_ghi_id} moi={xem.han_moi} coLoi={setKhoa} />
          {loi && <p role="alert" className="mt-2 text-[12.5px] text-red-700">{loi}</p>}
        </HopThoai>)}
    </section>
  );
}
