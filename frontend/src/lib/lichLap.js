// Lịch lắp tuần (262, docs/18 2.3): xếp thẻ Lắp đặt vào 7 ngày từ thứ Hai theo ngày giao / ngày lắp. Một thẻ có thể hiện hai lần (giao + lắp).
const cong = (iso, n) => { const d = new Date(`${iso}T00:00:00Z`); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
/** Thứ Hai của tuần chứa ngày iso */
export function dauTuan(iso) { const d = new Date(`${iso}T00:00:00Z`); return cong(iso, -((d.getUTCDay() + 6) % 7)); }
export const congNgay = cong;

/** ds: thẻ ds_ban_ghi (ngay_giao, ngay_lap, phu_trach…). nguoi: tên phụ trách để lọc ('' = tất cả). → [{ ngay, viec: [{ loai, b }] }] × 7 */
export function lichTuan(ds, dau, nguoi = '') {
  const ngay = Array.from({ length: 7 }, (_, i) => cong(dau, i));
  const theo = Object.fromEntries(ngay.map((n) => [n, []]));
  for (const b of ds || []) {
    if (nguoi && (b.phu_trach || '') !== nguoi) continue;
    if (theo[b.ngay_giao]) theo[b.ngay_giao].push({ loai: 'giao', b });
    if (theo[b.ngay_lap]) theo[b.ngay_lap].push({ loai: 'lap', b });
  }
  // trong một ngày: giao trước lắp, rồi theo số thẻ
  return ngay.map((n) => ({ ngay: n, viec: theo[n].sort((x, y) => (x.loai === y.loai ? x.b.so - y.b.so : x.loai === 'giao' ? -1 : 1)) }));
}
