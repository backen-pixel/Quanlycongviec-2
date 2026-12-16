// Lịch lắp tuần (262, docs/18 2.3): xếp thẻ Lắp đặt vào 7 ngày từ thứ Hai theo ngày giao / ngày lắp. Một thẻ có thể hiện hai lần (giao + lắp).
const cong = (iso, n) => { const d = new Date(`${iso}T00:00:00Z`); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
/** Thứ Hai của tuần chứa ngày iso */
export function dauTuan(iso) { const d = new Date(`${iso}T00:00:00Z`); return cong(iso, -((d.getUTCDay() + 6) % 7)); }
export const congNgay = cong;
export const CHUA_BAT_LDVC = 'Công ty đang chọn chưa dùng mục Lắp đặt – Vận chuyển. Nhờ quản trị bật ở Cấu hình công ty, hoặc đổi sang công ty có Lắp đặt.';

/**
 * ds: thẻ Lắp đặt (tra_lap_dat — ngay_giao, ngay_lap, so_ngay_lap, phu_trach, nguoi_tham_gia…). nguoi: tên để lọc ('' = tất cả) —
 * khớp người phụ trách HOẶC người tham gia (298: đội lắp thường là người tham gia). Lắp nhiều ngày hiện ở từng ngày, kèm "ngày i/n".
 * → [{ ngay, viec: [{ loai, b, thu?, tong? }] }] × 7
 */
export function lichTuan(ds, dau, nguoi = '') {
  const ngay = Array.from({ length: 7 }, (_, i) => cong(dau, i));
  const theo = Object.fromEntries(ngay.map((n) => [n, []]));
  for (const b of ds || []) {
    if (nguoi && (b.phu_trach || '') !== nguoi && !(b.nguoi_tham_gia || []).includes(nguoi)) continue;
    if (theo[b.ngay_giao]) theo[b.ngay_giao].push({ loai: 'giao', b });
    const tong = Math.max(1, b.so_ngay_lap || 1);
    for (let i = 0; b.ngay_lap && i < tong; i += 1) {
      const n = cong(b.ngay_lap, i);
      if (theo[n]) theo[n].push({ loai: 'lap', b, ...(tong > 1 && { thu: i + 1, tong }) });
    }
  }
  // trong một ngày: giao trước lắp, rồi theo số thẻ
  return ngay.map((n) => ({ ngay: n, viec: theo[n].sort((x, y) => (x.loai === y.loai ? x.b.so - y.b.so : x.loai === 'giao' ? -1 : 1)) }));
}

const ddmm = (iso) => (iso ? `${iso.slice(8, 10)}/${iso.slice(5, 7)}/${iso.slice(0, 4)}` : 'chưa hẹn');
/**
 * 17 (bai-hoc.md 5.1, ca 5): mẫu tin báo khách dời lịch lắp — Sale chép rồi tự gửi (Zalo, tin nhắn); hệ thống KHÔNG tự gửi khách.
 * Không đưa lý do nội bộ vào tin (thiếu ván, lỗi xưởng…); Sale tự thêm nếu cần.
 */
export function tinDoiLich({ khach, cu, moi }) {
  return `Chào ${khach ? `anh/chị ${khach}` : 'anh/chị'}, bên em xin báo lịch lắp đặt dời từ ngày ${ddmm(cu)} sang ngày ${ddmm(moi)}. `
    + 'Mong anh/chị thông cảm; nếu ngày mới chưa tiện, anh/chị nhắn lại để bên em sắp xếp. Cảm ơn anh/chị!';
}
