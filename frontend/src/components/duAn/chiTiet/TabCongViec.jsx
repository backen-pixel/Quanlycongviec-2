/**
 * Tab Công việc và tab Phát sinh của Chi tiết dự án (285).
 *   Công việc (D5, 17/12 — làm được tại chỗ): gom theo khối Deal / Sản xuất / Lắp đặt, đếm xong / tổng; việc đang chặn chuyển cột và quá hạn lên đầu.
 *     Vòng tròn = đánh dấu xong / mở lại (PATCH việc của thẻ như trục chính — CSDL kiểm quyền); bấm tên việc → mở ngăn thẻ tới đúng việc
 *     (giao người, hạn, form). Lọc (HopLoc): Của tôi · Quá hạn · Đang chặn · Chưa xong. Đầu tab: Giao việc, Ghi phát sinh.
 *   Phát sinh: việc phát sinh + sổ phát sinh của các thẻ mình xem được; có phí chỉ hiện nhãn, không hiện số tiền.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CheckCircle2, Circle, FilePlus2, ListPlus, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import HopLoc from '../../HopLoc';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { TenThe, TheoThe, TRONG } from './chung';

const quaHan = (v, hom) => !v.xong && !!v.han && v.han < hom;
const LOC = [['cua_toi', 'Của tôi'], ['qua_han', 'Quá hạn'], ['dang_chan', 'Đang chặn chuyển cột'], ['chua_xong', 'Chưa xong']];

export function TabCongViec({ d, moThe, lamMoi, giaoViec }) {
  const hom = homNay();
  const { toi } = useAuth();
  const [loc, setLoc] = useState({});
  const [dang, setDang] = useState(null);
  const [loi, setLoi] = useState('');
  // shortcut: "Của tôi" so theo họ tên (chi_tiet_du_an chỉ trả tên người làm), trùng tên thì lẫn; cần đúng thì trả thêm id người làm
  const hop = (v) => (!loc.cua_toi || v.nguoi_lam === toi?.nhan_vien?.ho_ten) && (!loc.qua_han || quaHan(v, hom)) && (!loc.dang_chan || v.dang_chan) && (!loc.chua_xong || !v.xong);
  const cua = (x) => d.viec.filter((v) => v.ban_ghi_id === x.id);
  // chưa xong trước; trong đó đang chặn → quá hạn → hạn gần
  const xep = (a, b) => (a.xong - b.xong) || (b.dang_chan - a.dang_chan) || (quaHan(b, hom) - quaHan(a, hom)) || (a.han || '9').localeCompare(b.han || '9');
  const datXong = async (v) => {
    setDang(v.id); setLoi('');
    try { await api.patch(`/ban-ghi/${v.ban_ghi_id}/viec/${v.id}`, { xong: !v.xong }); await lamMoi?.(); }
    catch (e) { setLoi(`${v.tieu_de}: ${loiCua(e)}`); } finally { setDang(null); }
  };
  return (<>
    <div className="mb-3 flex flex-wrap items-center gap-2">
      <HopLoc khoa="du-an-cong-viec" chip={LOC.filter(([k]) => loc[k]).map(([k, nhan]) => ({ khoa: k, nhan, bo: () => setLoc((l) => ({ ...l, [k]: false })) }))} onXoa={() => setLoc({})}>
        <div className="space-y-2">
          {LOC.map(([k, nhan]) => (
            <label key={k} className="flex items-center gap-2 text-[13px] text-slate-700">
              <input type="checkbox" checked={!!loc[k]} onChange={(e) => setLoc((l) => ({ ...l, [k]: e.target.checked }))} className="size-4 rounded border-slate-300" />{nhan}</label>))}
        </div>
      </HopLoc>
      <span className="flex-1" />
      {giaoViec && <button type="button" onClick={giaoViec} className="nut nut-phu !h-9 text-[13px]"><ListPlus className="size-4" aria-hidden />Giao việc</button>}
      {d.deal.mo_duoc && moThe && <button type="button" onClick={() => moThe({ ...d.deal, tab: 'phat_sinh' })} className="nut nut-phu !h-9 text-[13px]"><FilePlus2 className="size-4" aria-hidden />Ghi phát sinh</button>}
    </div>
    <BaoLoi>{loi}</BaoLoi>
    <TheoThe d={d} gi="công việc" phai={(x) => { const ds = cua(x); return ds.length > 0 && <span className="so font-semibold">{ds.filter((v) => v.xong).length} / {ds.length} việc xong</span>; }}>
      {(x) => {
        const tat = cua(x);
        const ds = tat.filter(hop).sort(xep);
        if (!tat.length) return <p className="py-3 text-[13px] text-slate-500">Thẻ này chưa có việc nào. Mở thẻ, tab Công việc để thêm.</p>;
        if (!ds.length) return <p className="py-3 text-[13px] text-slate-500">Không có việc nào khớp bộ lọc.</p>;
        return (
          <ul className="divide-y divide-slate-100">
            {ds.map((v) => (
              <li key={v.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2 text-[13px]">
                <button type="button" disabled={dang === v.id} onClick={() => datXong(v)} aria-label={`${v.xong ? 'Mở lại việc' : 'Đánh dấu xong'} ${v.tieu_de}`}
                  title={v.xong ? 'Mở lại việc' : 'Đánh dấu xong'} className="-m-1.5 grid size-8 shrink-0 place-items-center rounded-full hover:bg-slate-100">
                  {dang === v.id ? <Loader2 className="size-4 animate-spin text-slate-400" aria-hidden />
                    : v.xong ? <CheckCircle2 className="size-4 text-emerald-600" aria-hidden /> : <Circle className="size-4 text-slate-400" aria-hidden />}</button>
                {moThe ? (
                  <button type="button" onClick={() => moThe({ ...x, tab: 'cong_viec', viec: v.id })} title="Mở thẻ tới đúng việc này"
                    className={clsx('min-w-0 flex-1 basis-48 text-left hover:text-accent-700 hover:underline', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</button>
                ) : <span className={clsx('min-w-0 flex-1 basis-48', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</span>}
                {v.dang_chan && <Nhan mau="do">Đang chặn chuyển cột</Nhan>}
                {v.phat_sinh && <Nhan mau="vang">Phát sinh</Nhan>}
                <span className="text-slate-600">{v.nguoi_lam || 'Chưa giao'}</span>
                {v.han && <span className={clsx('so', quaHan(v, hom) ? 'font-semibold text-rose-600' : 'text-slate-500')}>{quaHan(v, hom) ? 'Quá hạn ' : 'Hạn '}{ngayVN(v.han)}{v.han_gio && ` ${v.han_gio}`}</span>}
              </li>))}
          </ul>);
      }}
    </TheoThe>
  </>);
}

const NGUON = { khach: 'Khách', noi_bo: 'Nội bộ', ben_thu_ba: 'Bên thứ ba' };

export function TabPhatSinh({ d }) {
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  if (!d.phat_sinh.length) {
    return <p className={TRONG}>Chưa có phát sinh nào trên các thẻ bạn xem được. Tạo phát sinh ở <Link to="/projects/changes" className="text-accent-700 hover:underline">Dự án → Quản lý phát sinh</Link>.</p>;
  }
  return (
    <section className="the p-4 sm:p-5">
      <ul className="divide-y divide-slate-100">
        {d.phat_sinh.map((p) => (
          <li key={`${p.kieu}-${p.id}`} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2.5 text-[13px]">
            <span className="min-w-0 flex-1 basis-56">
              <span className={clsx('block font-medium', p.kieu === 'viec' && p.xong && 'text-slate-500 line-through')}>{p.tieu_de}</span>
              <span className="block truncate text-xs text-slate-500"><TenThe x={the.get(p.ban_ghi_id)} /> · {the.get(p.ban_ghi_id).cong_ty}{p.ghi_chu && ` · ${p.ghi_chu}`}</span>
            </span>
            {p.loai && p.loai !== p.tieu_de && <Nhan>{p.loai}</Nhan>}
            <Nhan mau={p.co_phi ? 'vang' : 'xam'}>{p.co_phi ? 'Có phí' : 'Không phí'}</Nhan>
            {p.nguon && <span className="text-slate-600">Nguồn: {NGUON[p.nguon] || p.nguon}</span>}
            <span className="text-slate-600">{p.nguoi || 'Chưa giao'}</span>
            {p.han && <span className="so text-slate-500">{ngayVN(p.han)}</span>}
            {p.kieu === 'so' ? <Nhan mau="lam">Đã ghi sổ</Nhan> : <Nhan mau={p.xong ? 'xanh' : 'vang'}>{p.xong ? 'Đã xong' : 'Đang xử lý'}</Nhan>}
          </li>))}
      </ul>
    </section>
  );
}
