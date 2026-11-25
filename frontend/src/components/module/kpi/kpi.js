/** Tên sự kiện KPI (migration 100) — dùng chung cho Cài đặt KPI, Xếp hạng, Scorecard. */
export const SU_KIEN = [
  ['the_moi', 'Thẻ mới', 'Thẻ được tạo và giao cho người phụ trách'],
  ['vao_buoc', 'Vào giai đoạn', 'Thẻ tới một giai đoạn cụ thể'],
  ['chuyen_deal', 'Chuyển Deal', 'Thẻ sang pipeline Deal lần đầu'],
  ['chuyen_khach', 'Thành khách', 'Thẻ sang pipeline Khách hàng lần đầu'],
  ['chot', 'Chốt', 'Thẻ vào giai đoạn Hoàn thành (thắng)'],
  ['thua', 'Thua / huỷ', 'Thẻ vào giai đoạn Huỷ'],
];
export const TEN_SU_KIEN = Object.fromEntries(SU_KIEN.map(([k, t]) => [k, t]));
/** Bộ mặc định như QLCV1 (thắng +10, thua −1) cộng thẻ mới +1, chuyển Deal +3. */
export const QUY_TAC_MAC_DINH = [['the_moi', 1], ['chuyen_deal', 3], ['chot', 10], ['thua', -1]].map(([su_kien, diem]) => ({ su_kien, diem, dang_dung: true }));
export const soDiem = (v) => Number(v ?? 0).toLocaleString('vi-VN', { maximumFractionDigits: 2 });
export const thangNay = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`; };
