// 5.9 Bảng điều phối đội lắp: mỗi đội (người phụ trách thẻ Lắp đặt) một hàng × 7 ngày, thẻ nằm theo ngày lấy hàng / ngày lắp (lichTuan).
//   Kéo thả chỉ dùng đường ghi sẵn có: ngày lấy hàng = dat_ngay_giao, đội = sửa phụ trách (sua_ban_ghi). Ngày lắp đặt ở deal — kéo thẻ
//   "Lắp" sang ngày khác chỉ mở đề nghị dời ngày lắp (415, Sale duyệt). 496: trùng lịch lắp xét buổi sáng / chiều.
import { congNgay, lichTuan } from './lichLap.js';

export const CHUA_GIAO = '';   // hàng "Chưa giao đội"

/** Buổi của một lượt lắp: ngày thứ 2 trở đi của lắp nhiều ngày, hoặc chưa có giờ = cả ngày; giờ < 12:00 = sáng, còn lại chiều. */
export const buoiLap = (v) => (v.thu > 1 || !v.b.gio_lap ? 'ca_ngay' : v.b.gio_lap.slice(0, 5) < '12:00' ? 'sang' : 'chieu');

/** Cảnh báo trùng lịch của một ô (một đội, một ngày): ≥ 2 thẻ lắp đụng buổi (sáng một nhà, chiều một nhà thì không; cả ngày / chưa giờ
 *  đụng mọi lượt khác), hoặc ≥ 2 thẻ lấy hàng cùng giờ. Thẻ đã kết thúc không tính. → chuỗi | null */
export function trungLich(viec) {
  const mo = viec.filter((v) => !v.b.ket_thuc);
  const buoi = mo.filter((v) => v.loai === 'lap').map(buoiLap);
  const dem = (x) => buoi.filter((y) => y === x).length;
  if (buoi.length >= 2 && dem('ca_ngay')) return `${buoi.length} thẻ lắp cùng ngày`;
  for (const [b, chu] of [['sang', 'sáng'], ['chieu', 'chiều']]) if (dem(b) >= 2) return `${dem(b)} thẻ lắp cùng buổi ${chu}`;
  const gio = {};
  for (const v of mo) if (v.loai === 'giao' && v.b.gio_giao) gio[v.b.gio_giao] = (gio[v.b.gio_giao] || 0) + 1;
  const g = Object.entries(gio).find(([, n]) => n >= 2);
  return g ? `${g[1]} thẻ lấy hàng cùng giờ ${g[0]}` : null;
}

/** ds = tra_lap_dat; dau = thứ Hai. → { ngay[7], doi[] (tên, '' = chưa giao ở cuối), o{ 'doi|ngay': viec[] }, trung{ 'doi|ngay': câu } } */
export function bangDieuPhoi(ds, dau) {
  const tuan = lichTuan(ds, dau);
  const doi = [...new Set((ds || []).map((b) => b.phu_trach || CHUA_GIAO).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi'));
  doi.push(CHUA_GIAO);
  const o = {};
  for (const d of tuan) for (const v of d.viec) (o[`${v.b.phu_trach || CHUA_GIAO}|${d.ngay}`] ||= []).push(v);
  const trung = {};
  for (const [k, vs] of Object.entries(o)) { const t = !k.startsWith(`${CHUA_GIAO}|`) && trungLich(vs); if (t) trung[k] = t; }
  return { ngay: tuan.map((d) => d.ngay), doi, o, trung };
}

/**
 * Thả thẻ v (một lượt giao / lắp của lichTuan) từ ngày tuNgay sang ô (denDoi, denNgay).
 * → null (không đổi gì) | { loi } | { de_nghi_lap } (ngày lắp mới để xin Sale dời) | { ngay_giao?, doi?, canh_bao? } — doi là tên đội mới ('' = bỏ giao).
 */
export function keoTha(v, tuNgay, denDoi, denNgay) {
  const doiNgay = denNgay !== tuNgay;
  const doiDoi = denDoi !== (v.b.phu_trach || CHUA_GIAO);
  if (!doiNgay && !doiDoi) return null;
  if (doiNgay && v.b.ket_thuc) return { loi: 'Thẻ đã kết thúc — không đổi ngày.' };
  if (doiNgay && v.loai === 'lap') {
    if (doiDoi) return { loi: 'Kéo thẻ Lắp sang ngày khác là xin Sale dời ngày lắp — đổi đội thì kéo dọc trong cùng ngày.' };
    // lắp nhiều ngày: kéo ngày thứ i thì cả khoảng dời theo cùng số ngày
    return { de_nghi_lap: congNgay(v.b.ngay_lap, Math.round((Date.parse(denNgay) - Date.parse(tuNgay)) / 864e5)) };
  }
  return {
    ...(doiNgay && { ngay_giao: denNgay }),
    ...(doiDoi && { doi: denDoi }),
    ...(doiNgay && v.b.ngay_lap && denNgay > v.b.ngay_lap && { canh_bao: 'Ngày lấy hàng sau ngày lắp' }),
  };
}

/**
 * Tên đội → id nhân viên trong danh sách người của công ty (/ban-ghi/nguoi). '' → null (bỏ giao).
 * shortcut: tra_lap_dat chỉ trả tên phụ trách, nên hai người cùng tên thì không kéo được (báo lỗi, đổi trong thẻ); thêm phu_trach_id vào tra_lap_dat nếu hay gặp.
 * → { id } | { loi }
 */
export function idDoi(nguoiDs, ten) {
  if (ten === CHUA_GIAO) return { id: null };
  const ds = (nguoiDs || []).filter((n) => n.ho_ten === ten);
  if (ds.length === 1) return { id: ds[0].id };
  return { loi: ds.length ? `Có ${ds.length} người tên "${ten}" — đổi phụ trách trong thẻ.` : `"${ten}" không còn trong công ty — đổi phụ trách trong thẻ.` };
}
