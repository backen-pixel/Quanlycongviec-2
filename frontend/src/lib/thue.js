export const QUAN_HE = { con: 'Con', vo_chong: 'Vợ / chồng', cha_me: 'Cha / mẹ', cha_me_vo_chong: 'Cha / mẹ vợ (chồng)', khac: 'Khác (nuôi dưỡng)' };
export const CACH_TINH = {
  luy_tien: 'Lũy tiến từng phần (cư trú, HĐ từ 3 tháng)',
  khau_tru: 'Khấu trừ 10% (HĐ dưới 3 tháng / không HĐ)',
  khong_cu_tru: 'Không cư trú — 20%',
};
export const VUNG = { 1: 'Vùng I', 2: 'Vùng II', 3: 'Vùng III', 4: 'Vùng IV' };

/** '2026-03-01' → '03/2026' */
export const thangVN = (d) => (d ? `${d.slice(5, 7)}/${d.slice(0, 4)}` : '');

export const LOAI_NGHI = {
  phep_nam: { ten: 'Phép năm', moTa: 'Có lương, trừ vào quỹ phép', mau: 'lam' },
  viec_rieng: { ten: 'Việc riêng có lương', moTa: 'Kết hôn 3 ngày, con kết hôn 1, tang cha mẹ / vợ chồng / con 3 (Điều 115)', mau: 'xanh' },
  khong_luong: { ten: 'Không lương', moTa: 'Trừ lương theo ngày công', mau: 'xam' },
  om_dau: { ten: 'Ốm đau', moTa: 'BHXH chi trả, công ty không trả lương', mau: 'vang' },
  thai_san: { ten: 'Thai sản', moTa: 'BHXH chi trả, công ty không trả lương', mau: 'vang' },
};
export const TRANG_THAI_DON = {
  cho_duyet: ['Chờ duyệt', 'vang'], da_duyet: ['Đã duyệt', 'xanh'], tu_choi: ['Từ chối', 'do'], da_huy: ['Đã huỷ', 'xam'],
};
export const THU = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
