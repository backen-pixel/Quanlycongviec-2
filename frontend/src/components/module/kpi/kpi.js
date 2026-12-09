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
/** Phân hệ bán hàng (CRM / Marketing) có Lead → Deal → Khách; phân hệ khác chỉ có thẻ mới / hoàn thành / huỷ. */
export const BAN_HANG = (ma) => ma === 'crm' || ma === 'marketing';
const CHU_KHAC = { chot: ['Hoàn thành', 'Thẻ vào giai đoạn Hoàn thành'], thua: ['Huỷ', 'Thẻ vào giai đoạn Huỷ'] };
/** Danh sách sự kiện KPI với chữ đúng phân hệ (CRM giữ nguyên). */
export const suKienCua = (ma) => (BAN_HANG(ma) ? SU_KIEN : SU_KIEN.map(([k, t, g]) => (CHU_KHAC[k] ? [k, ...CHU_KHAC[k]] : [k, t, g])));
export const tenSuKienCua = (ma) => Object.fromEntries(suKienCua(ma).map(([k, t]) => [k, t]));
/** Sự kiện thêm được cho phân hệ: bỏ chuyển Deal / thành khách ở phân hệ không có pipeline bán hàng. */
export const suKienThem = (ma) => suKienCua(ma).filter(([k]) => BAN_HANG(ma) || (k !== 'chuyen_deal' && k !== 'chuyen_khach'));
export const quyTacMacDinh = (ma) => QUY_TAC_MAC_DINH.filter((q) => BAN_HANG(ma) || q.su_kien !== 'chuyen_deal');
export const QUY_TAC_MAC_DINH = [['the_moi', 1], ['chuyen_deal', 3], ['chot', 10], ['thua', -1]].map(([su_kien, diem]) => ({ su_kien, diem, dang_dung: true }));
export const soDiem = (v) => Number(v ?? 0).toLocaleString('vi-VN', { maximumFractionDigits: 2 });
export const thangNay = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`; };
