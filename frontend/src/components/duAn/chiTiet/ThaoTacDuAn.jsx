/**
 * Nút "Thao tác" của trang dự án (docs/29): MỘT nút ở đầu trang, mở danh sách hành động — thay hàng nút rải rác cũ (5.5).
 *   Giao việc / Gia hạn deal: chỉ khi sửa được deal (quyen_du_an 422 — hàm đích vẫn tự kiểm).
 *   Kế hoạch SX & VC/LĐ: chỉ khi deal cho lập kế hoạch (ke_hoach của chi_tiet_du_an). Làm mới: luôn có.
 * Nhắc / đề nghị đổi hạn thẻ Sản xuất / Lắp đặt vẫn ở từng hàng của dải giai đoạn (404, 415). Không đụng thẻ công ty khác.
 */
import { useEffect, useRef, useState } from 'react';
import { CalendarClock, ChevronDown, Factory, ListPlus, Loader2, RefreshCw } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import ONgay from '../../ONgay';
import HopGiaHan from '../../module/HopGiaHan';
import HopGiaoViec from '../../module/HopGiaoViec';
import HopKeHoachSx from '../../module/khoi/HopKeHoachSx';

/** Quyền sửa deal (quyen_du_an 422) — dùng chung cho nút Thao tác và thanh nút điều khiển nhanh của trang. */
export function useSuaDeal(deal) {
  const [sua, setSua] = useState(false);
  useEffect(() => {
    let bo = false;
    if (deal.xem) api.get(`/du-an/${deal.id}/quyen`).then((r) => { if (!bo) setSua(!!r.data?.sua); }).catch(() => {});
    return () => { bo = true; };
  }, [deal.id, deal.xem]);
  return sua;
}

/** hop / setHop do trang giữ: thanh nút điều khiển nhanh mở cùng các hộp thoại này ('viec' | 'han' | 'ke_hoach' | { moi }). */
export default function ThaoTacDuAn({ deal, sua, hop, setHop, lamMoi, xong }) {
  const [mo, setMo] = useState(false);
  const [nguoiDs, setNguoiDs] = useState([]);
  const goc = useRef(null);
  useEffect(() => {
    if (hop === 'viec' && !nguoiDs.length) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: deal.cong_ty_id } }).then((r) => setNguoiDs(r.data)).catch(() => {});
  }, [hop, deal.cong_ty_id, nguoiDs.length]);
  useEffect(() => {   // bấm ra ngoài thì đóng
    if (!mo) return undefined;
    const ngoai = (e) => { if (!goc.current?.contains(e.target)) setMo(false); };
    document.addEventListener('mousedown', ngoai);
    return () => document.removeEventListener('mousedown', ngoai);
  }, [mo]);

  const doiHan = async (body) => {
    try { await api.patch(`/ban-ghi/${deal.id}`, body); } catch (e) { return loiCua(e); }
    setHop(null); xong(body.han_chot ? `Đã đổi hạn deal sang ${ngayVN(body.han_chot)}.` : 'Đã bỏ hạn deal.'); return '';
  };
  const chon = (k) => { setMo(false); if (k === 'lam_moi') lamMoi(); else setHop(k); };
  const Muc = ({ k, Icon, children, ...p }) => (   // data-huong-dan ghi chữ cố định ở chỗ gọi: test kho hướng dẫn tìm đúng chuỗi đó
    <li role="none"><button type="button" role="menuitem" onClick={() => chon(k)} {...p}
      className="flex w-full items-center gap-2 rounded-lg px-3 py-2 text-left text-[13px] font-medium text-slate-700 hover:bg-slate-50 focus-visible:bg-slate-50">
      <Icon className="size-4 text-slate-500" aria-hidden />{children}</button></li>);
  return (
    <div ref={goc} className="relative" onKeyDown={(e) => { if (e.key === 'Escape' && mo) { e.stopPropagation(); setMo(false); } }}>
      <button type="button" onClick={() => setMo(!mo)} aria-expanded={mo} aria-haspopup="menu" className="nut nut-chinh" data-huong-dan="thao-tac-du-an">
        Thao tác<ChevronDown className={`size-4 transition ${mo ? 'rotate-180' : ''}`} aria-hidden /></button>
      {mo && (
        <ul role="menu" aria-label="Thao tác trên dự án" className="absolute right-0 z-30 mt-1.5 w-64 rounded-xl max-sm:left-0 max-sm:right-auto border border-slate-200 bg-white p-1 shadow-lg">
          {sua && <Muc k="viec" Icon={ListPlus} data-huong-dan="giao-viec-du-an">Giao việc trên deal</Muc>}
          {sua && <Muc k="han" Icon={CalendarClock} data-huong-dan="gia-han-du-an">{deal.han_chot ? `Gia hạn deal · ${ngayVN(deal.han_chot)}` : 'Đặt hạn deal'}</Muc>}
          {deal.ke_hoach && <Muc k="ke_hoach" Icon={Factory} data-huong-dan="ke-hoach-sx-du-an">Kế hoạch SX & VC/LĐ</Muc>}
          <Muc k="lam_moi" Icon={RefreshCw}>Làm mới</Muc>
        </ul>)}
      {hop === 'viec' && <HopGiaoViec the={deal} nguoiDs={nguoiDs} dong={() => setHop(null)} xong={(ten) => { setHop(null); xong(`Đã giao "${ten}" trên deal #${deal.so}.`); }} />}
      {hop === 'han' && <HopChonHan cu={deal.han_chot} dong={() => setHop(null)}
        chon={(moi) => (deal.han_chot ? setHop({ moi }) : doiHan({ han_chot: moi }))} />}
      {hop?.moi && <HopGiaHan cu={deal.han_chot} moi={hop.moi} dong={() => setHop(null)} luu={(x) => doiHan({ han_chot: hop.moi, ...x })} />}
      {hop === 'ke_hoach' && <HopKeHoachSx the={deal} dong={() => setHop(null)} xong={(m) => { setHop(null); xong(m); }} />}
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
