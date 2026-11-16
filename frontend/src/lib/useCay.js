import { useCallback, useEffect, useState } from 'react';
import api, { loiCua } from './api';

/** Cây tổ chức thấy được: { he_sinh_thai, cong_ty, phong_ban, khu_vuc, chuc_danh, so_nguoi } */
export function useCay() {
  const [cay, setCay] = useState(null);
  const [loi, setLoi] = useState('');

  const taiLai = useCallback(() => {
    setLoi('');
    return api.get('/to-chuc/cay').then((r) => setCay(r.data)).catch((e) => setLoi(loiCua(e)));
  }, []);

  useEffect(() => { taiLai(); }, [taiLai]);
  return { cay, loi, taiLai };
}

/** Danh mục đang hoạt động của một công ty, để làm dropdown lọc / form. */
export function danhMucCua(cay, congTyId) {
  const loc = (ds) => (ds || []).filter((x) => x.cong_ty_id === congTyId && x.dang_hoat_dong);
  return { phongBan: loc(cay?.phong_ban), khuVuc: loc(cay?.khu_vuc), chucDanh: loc(cay?.chuc_danh) };
}
