/**
 * C-37 / X-18: dải "Chưa tiếp nhận · [Tiếp nhận]" ở đầu thẻ Sản xuất / Lắp đặt, ngoài tab.
 * Điện thoại / máy tính bảng mở thẻ ở tab Công việc, cột Thông tin (có nút Tiếp nhận của KhoiSanXuat) bị ẩn —
 * thông báo bảo "Bấm Tiếp nhận" thì nút phải ở màn đầu. Máy tính có cột Thông tin mở thì dải ẩn (lg:hidden qua className).
 */
import { useState } from 'react';
import { CheckCircle2, Inbox, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';

export default function DaiTiepNhan({ the: d, duocSua, xong, className }) {
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const nguon = d.lien_ket?.find((x) => x.chieu === 've');
  if (!nguon || d.tiep_nhan_luc || d.ket_thuc_luc) return null;
  const tiepNhan = async () => {
    setLoi(''); setDang(true);
    try { await api.post(`/ban-ghi/${d.id}/tiep-nhan`); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  return (
    <div className={className}>
      <div className="flex flex-wrap items-center gap-2 rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-800">
        <Inbox className="size-4 shrink-0" aria-hidden /><span className="min-w-0 flex-1 font-semibold">Chưa tiếp nhận lệnh</span>
        {duocSua && <button onClick={tiepNhan} disabled={dang} data-huong-dan="tiep-nhan-san-xuat" className="nut nut-chinh !h-11 text-[14px]">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCircle2 className="size-4" aria-hidden />}Tiếp nhận</button>}
      </div>
      {loi && <p role="alert" className="mt-1 text-[12.5px] text-rose-700">{loi}</p>}
    </div>
  );
}
