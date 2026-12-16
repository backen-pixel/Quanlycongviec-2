/** 505–506: nhãn cảnh báo của thẻ — "Tạm dừng · lý do" (deal tạm dừng lệnh; thẻ Sản xuất / Lắp đặt cùng công ty) và "Chưa qua cổng"
 *  (thẻ Lắp đặt từ hôm trước ngày lấy hàng, deal chưa thu đủ đợt tới hạn). Dữ liệu: POST /ban-ghi/canh-bao (Kanban) hoặc trường canh_bao của lịch lắp. */
import { useEffect, useState } from 'react';
import { PauseCircle, ShieldAlert } from 'lucide-react';
import api from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { Nhan } from '../HuyHieu';

export const lyDoDung = (t) => [t.ten, t.ghi_chu].filter(Boolean).join(' — ');

export function NhanCanhBao({ x }) {
  if (!x) return null;
  return <>
    {x.tam_dung && <span title={`${lyDoDung(x.tam_dung)} · ${x.tam_dung.nguoi || '—'} dừng lúc ${gioNgayVN(x.tam_dung.luc)}. Hỏi Sale mở lại lệnh.`}>
      <Nhan mau="do"><PauseCircle className="size-3" aria-hidden />Tạm dừng · {x.tam_dung.ten}</Nhan></span>}
    {x.chua_qua_cong && <span title="Sắp tới ngày lấy hàng mà deal chưa thu đủ các đợt tới hạn — chưa chuyển qua Cổng giao hàng được. Báo Sale / kế toán.">
      <Nhan mau="vang"><ShieldAlert className="size-3" aria-hidden />Chưa qua cổng</Nhan></span>}
  </>;
}

/** { id thẻ: cảnh báo } cho danh sách thẻ; bat = false thì không tải. Tải lại khi danh sách id hoặc lan đổi. */
export function useCanhBao(ids, bat = true, lan = 0) {
  const [cb, setCb] = useState({});
  const khoa = bat ? ids.slice(0, 500).join(',') : '';   // shortcut: quá 500 thẻ thì thẻ sau không có nhãn — lọc Kanban hẹp lại là thấy
  useEffect(() => {
    if (!khoa) { setCb({}); return undefined; }
    let bo = false;
    api.post('/ban-ghi/canh-bao', { ids: khoa.split(',') }).then((r) => { if (!bo) setCb(r.data || {}); }).catch(() => {});
    return () => { bo = true; };
  }, [khoa, lan]);
  return cb;
}
