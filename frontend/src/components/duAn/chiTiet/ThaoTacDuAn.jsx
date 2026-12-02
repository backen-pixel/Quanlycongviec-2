/**
 * Thao tác ngay trên trang dự án (báo cáo PM 5.5), chỉ trên DEAL và chỉ khi mình sửa được deal (quyen_du_an 422 — hàm đích vẫn tự kiểm):
 *   Giao việc trên deal (HopGiaoViec, như trang Giao việc) · Gia hạn deal (chọn hạn mới → HopGiaHan bắt bên gây trễ + lý do khi đã có hạn).
 * Nhắc thẻ Sản xuất / Lắp đặt (404) nằm ở ba ô chuỗi thẻ; Kế hoạch SX & VC/LĐ ở đầu trang. Không đụng thẻ công ty khác.
 */
import { useEffect, useState } from 'react';
import { CalendarClock, ListPlus, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import ONgay from '../../ONgay';
import HopGiaHan from '../../module/HopGiaHan';
import HopGiaoViec from '../../module/HopGiaoViec';

export default function ThaoTacDuAn({ deal, xong }) {
  const [sua, setSua] = useState(false);
  const [hop, setHop] = useState(null);   // 'viec' | 'han' | { moi } (chờ lý do gia hạn)
  const [nguoiDs, setNguoiDs] = useState([]);
  useEffect(() => {
    let bo = false;
    api.get(`/du-an/${deal.id}/quyen`).then((r) => { if (!bo) setSua(!!r.data?.sua); }).catch(() => {});
    return () => { bo = true; };
  }, [deal.id]);
  useEffect(() => {
    if (hop === 'viec' && !nguoiDs.length) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: deal.cong_ty_id } }).then((r) => setNguoiDs(r.data)).catch(() => {});
  }, [hop, deal.cong_ty_id, nguoiDs.length]);
  if (!sua) return null;
  const doiHan = async (body) => {
    try { await api.patch(`/ban-ghi/${deal.id}`, body); } catch (e) { return loiCua(e); }
    setHop(null); xong(body.han_chot ? `Đã đổi hạn deal sang ${ngayVN(body.han_chot)}.` : 'Đã bỏ hạn deal.'); return '';
  };
  return (
    <div className="mb-4 flex flex-wrap items-center gap-2" role="group" aria-label="Thao tác trên deal">
      <span className="text-[12px] font-semibold uppercase tracking-wide text-slate-500">Trên deal</span>
      <button type="button" onClick={() => setHop('viec')} className="nut nut-phu !h-9 text-[13px]" data-huong-dan="giao-viec-du-an"><ListPlus className="size-4" aria-hidden />Giao việc</button>
      <button type="button" onClick={() => setHop('han')} className="nut nut-phu !h-9 text-[13px]" data-huong-dan="gia-han-du-an">
        <CalendarClock className="size-4" aria-hidden />Gia hạn{deal.han_chot && <span className="so font-normal text-slate-500">· {ngayVN(deal.han_chot)}</span>}</button>
      {hop === 'viec' && <HopGiaoViec the={deal} nguoiDs={nguoiDs} dong={() => setHop(null)} xong={(ten) => { setHop(null); xong(`Đã giao "${ten}" trên deal #${deal.so}.`); }} />}
      {hop === 'han' && <HopChonHan cu={deal.han_chot} dong={() => setHop(null)}
        chon={(moi) => (deal.han_chot ? setHop({ moi }) : doiHan({ han_chot: moi }))} />}
      {hop?.moi && <HopGiaHan cu={deal.han_chot} moi={hop.moi} dong={() => setHop(null)} luu={(x) => doiHan({ han_chot: hop.moi, ...x })} />}
    </div>
  );
}

// bước 1: chọn hạn mới; deal đã có hạn thì bước 2 là HopGiaHan (lý do + bên gây trễ), chưa có thì đặt luôn
function HopChonHan({ cu, dong, chon }) {
  const [moi, setMoi] = useState(cu || '');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const ok = async () => {
    setDang(true); setLoi('');
    const l = await chon(moi);
    if (l) { setLoi(l); setDang(false); }
  };
  return (
    <HopThoai tieuDe={cu ? 'Gia hạn deal' : 'Đặt hạn deal'} moTa={cu ? `Hạn hiện tại ${ngayVN(cu)}` : 'Deal chưa có hạn chót'} dong={dong}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="button" onClick={ok} disabled={!moi || moi === cu || dang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{cu ? 'Tiếp' : 'Đặt hạn'}</button></>}>
      <label className="block"><span className="nhan-truong">Hạn mới *</span><ONgay value={moi} onChange={(e) => setMoi(e.target.value)} className="o-nhap" /></label>
      <BaoLoi>{loi}</BaoLoi>
    </HopThoai>
  );
}
