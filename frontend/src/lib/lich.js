import { useCallback, useEffect, useState } from 'react';
import api from './api';

/** Date → 'YYYY-MM-DD' theo giờ máy (không lệch múi giờ như toISOString). */
export const ymd = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
export const ngayCua = (s) => new Date(`${s}T00:00`);

/** Các ô lịch tháng (tuần bắt đầu thứ Hai), gồm ngày của tháng trước/sau cho đủ tuần. */
export function oThang(nam, thang) {
  const dau = new Date(nam, thang - 1, 1);
  const d = new Date(dau); d.setDate(1 - ((dau.getDay() + 6) % 7));
  const o = [];
  do { for (let i = 0; i < 7; i += 1) { o.push({ ngay: ymd(d), so: d.getDate(), thu: d.getDay(), trongThang: d.getMonth() === thang - 1 }); d.setDate(d.getDate() + 1); } }
  while (d.getMonth() === thang - 1);
  return o;
}
export const DAU_TUAN = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

/**
 * Lịch làm việc + ngày lễ của công ty, nạp theo năm khi cần.
 * congNgay(ngay) = công của ngày đó (0 nếu lễ / ngày nghỉ tuần) — cùng quy tắc DB dùng khi đếm đơn nghỉ.
 */
export function useLichCongTy(congTyId) {
  const [lich, setLich] = useState(null);
  const [le, setLe] = useState({}); // { 'YYYY-MM-DD': tên }
  const [daNap, setDaNap] = useState({});
  const napNam = useCallback((nam) => {
    if (!congTyId || daNap[nam]) return;
    setDaNap((x) => ({ ...x, [nam]: true }));
    api.get('/lich', { params: { cong_ty_id: congTyId, nam } }).then((r) => {
      setLich(r.data.lich);
      setLe((x) => ({ ...x, ...Object.fromEntries(r.data.ngay_le.map((l) => [l.ngay, l.ten])) }));
    }).catch(() => setDaNap((x) => ({ ...x, [nam]: false })));
  }, [congTyId, daNap]);
  useEffect(() => { setLich(null); setLe({}); setDaNap({}); }, [congTyId]);
  const congNgay = (ngay) => (le[ngay] || !lich ? 0 : lich.cong_ngay[ngayCua(ngay).getDay()]);
  return { lich, le, napNam, congNgay };
}

/** Số công dự kiến của một khoảng (nửa ngày = 0,5) — DB tính lại khi gửi đơn. */
export function demCong(tu, den, nuaNgay, congNgay) {
  if (!tu || !den || den < tu) return 0;
  if (nuaNgay) return congNgay(tu) > 0 ? 0.5 : 0;
  let s = 0;
  for (let d = ngayCua(tu); ymd(d) <= den; d.setDate(d.getDate() + 1)) s += congNgay(ymd(d));
  return s;
}
