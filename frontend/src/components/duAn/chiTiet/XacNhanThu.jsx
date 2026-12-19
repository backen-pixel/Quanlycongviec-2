/**
 * Khối "Kế toán xác nhận khoản thu" ở tab Tiền (623, docs/36 Q7.2 — CHỈ ĐÁNH DẤU): mỗi khoản thu của deal ghi đã / chưa được người thứ hai
 * có quyền chốt xác nhận. Không đổi cách tính đã thu / còn phải thu. Chưa xác nhận xếp trước. Nút Xác nhận chỉ hiện với người có quyền chốt
 * và không phải người ghi khoản đó (SQL kiểm lại); Bỏ xác nhận giữ vết ở CSDL. Lỗi / không có quyền / CSDL chưa có 623 → ẩn khối.
 */
import { useState } from 'react';
import { BadgeCheck, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayCuaLuc, ngayVN, tienVN } from '../../../lib/dinhDang';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { useLay } from './chung';

const HINH_THUC = { tien_mat: 'Tiền mặt', chuyen_khoan: 'Chuyển khoản', khac: 'Khác' };

export default function XacNhanThu({ d }) {
  const [lan, setLan] = useState(0);
  const [dang, setDang] = useState(null);
  const [loi, setLoi] = useState('');
  const r = useLay(`/chung-tu/ban-ghi/${d.deal.id}/xac-nhan-thu`, lan);
  const [cu, setCu] = useState(null);   // giữ danh sách cũ khi tải lại để khối không nháy
  if (r.data && r.data !== cu) setCu(r.data);
  const dl = r.data || cu;
  if (r.loi || !dl || !dl.thu.length) return null;
  const cho = dl.thu.filter((x) => !x.xac_nhan_luc).length;
  const bam = async (x, bo) => {
    setDang(x.id); setLoi('');
    try { await api.post(`/chung-tu/thu/${x.id}/xac-nhan`, bo ? { bo: true } : {}); setLan((n) => n + 1); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(null); }
  };
  return (
    <section className="the p-4 sm:p-5" aria-label="Kế toán xác nhận khoản thu" data-huong-dan="xac-nhan-khoan-thu">
      <h2 className="mb-1 flex flex-wrap items-baseline gap-2 text-lg font-semibold">Kế toán xác nhận khoản thu
        <span className="so text-[13px] font-normal text-slate-500">{cho ? `${cho} chờ xác nhận` : 'đã xác nhận hết'}</span></h2>
      <p className="mb-2 text-xs text-slate-500">Chỉ là dấu đối chiếu: người thứ hai có quyền chốt xác nhận đã nhận đúng tiền. Số "Đã thu" vẫn tính mọi khoản thu như cũ.</p>
      <BaoLoi>{loi}</BaoLoi>
      <ul className="divide-y divide-slate-100">
        {dl.thu.map((x) => (
          <li key={x.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2.5 text-[13px]">
            <span className="so w-24 shrink-0 text-slate-600">{ngayVN(x.ngay)}</span>
            <span className="min-w-0 flex-1 basis-48 text-slate-600">{[x.hoa_don, HINH_THUC[x.hinh_thuc] || x.hinh_thuc, x.nguoi && `ghi bởi ${x.nguoi}`].filter(Boolean).join(' · ')}</span>
            <span className="so font-semibold text-navy-900">{tienVN(x.so_tien)}</span>
            {x.xac_nhan_luc
              ? <Nhan mau="xanh">Đã xác nhận · {x.xac_nhan_boi} · {ngayCuaLuc(x.xac_nhan_luc)}</Nhan>
              : <Nhan mau="vang">Chờ xác nhận</Nhan>}
            {dl.chot && (x.xac_nhan_luc
              ? <button type="button" disabled={dang === x.id} onClick={() => bam(x, true)} className="text-xs font-semibold text-slate-500 hover:text-rose-600 hover:underline">Bỏ xác nhận</button>
              : x.cua_toi ? <span className="text-xs text-slate-500" title="Người ghi không tự xác nhận — cần người thứ hai có quyền chốt">Cần người khác xác nhận</span>
                : <button type="button" disabled={dang === x.id} onClick={() => bam(x, false)} className="nut nut-phu !h-8 shrink-0 !px-2.5 text-xs">
                  {dang === x.id ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <BadgeCheck className="size-3.5" aria-hidden />}Xác nhận</button>)}
          </li>))}
      </ul>
    </section>
  );
}
