/**
 * Số của các phần ERP trên Tổng quan dự án (docs/23 T2; GET /api/du-an-erp → tong_quan_erp, 288).
 * Bốn khối (Sản xuất, Giao – lắp, Phát sinh, Lịch tổng) cùng gọi hook này nhưng chỉ có MỘT lần gọi API cho mỗi công ty.
 * Trả về: undefined = đang tải · null = không có quyền (khối ẩn) · { loi } = lỗi khác · còn lại = { san_xuat, giao_lap, phat_sinh, lich, can_xu_ly }.
 */
import { useEffect, useState } from 'react';
import api, { loiCua } from '../../../lib/api';

// shortcut: gộp lần gọi bằng bộ nhớ 10 giây theo công ty — đủ cho các khối hiện cùng lúc; trang cần "Làm mới" tức thì thì gọi lamMoiTongQuanErp() rồi đổi key các khối
const nho = new Map();
const HAN_MS = 10000;

export function lamMoiTongQuanErp() { nho.clear(); }

function tai(congTyId) {
  const cu = nho.get(congTyId);
  if (cu && Date.now() - cu.luc < HAN_MS) return cu.hua;
  const hua = api.get('/du-an-erp', { params: { cong_ty_id: congTyId } })
    .then((r) => r.data ?? null)
    .catch((e) => {
      if (e.response?.status === 403) return null;
      nho.delete(congTyId);   // lỗi không giữ 10 giây: lần mở / Làm mới sau gọi lại ngay
      return { loi: loiCua(e) };
    });
  nho.set(congTyId, { luc: Date.now(), hua });
  return hua;
}

export default function useTongQuanErp(congTyId) {
  const [d, setD] = useState(undefined);
  useEffect(() => {
    if (!congTyId) return undefined;
    let con = true;
    setD(undefined);
    tai(congTyId).then((v) => con && setD(v));
    return () => { con = false; };
  }, [congTyId]);
  return d;
}

/** Lấy một phần cho một khối, giữ quy ước undefined / null / { loi } của KhungKhoi. */
export const phanCua = (d, khoa) => (d === undefined ? undefined : d?.loi ? d : d?.[khoa] ?? null);
