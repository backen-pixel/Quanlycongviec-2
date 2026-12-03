// Lắp đặt (470, 471): lịch lấy hàng lưu một lần bằng nút Lưu (đổi lịch đã hẹn cần lý do — SQL kiểm lại); mức sự cố công trình.

const gio5 = (g) => (g ? g.slice(0, 5) : '');

/** the = { ngay_giao, gio_giao } đang lưu; moi = { ngay, gio } trên ô. → đã đổi gì chưa */
export const daDoiGiao = (the, moi) => (moi.ngay || '') !== (the.ngay_giao || '') || (moi.gio || '') !== gio5(the.gio_giao);

/** Ngày / giờ ĐÃ hẹn mà đổi thì phải ghi lý do (đặt lần đầu thì không) — cùng luật với dat_lich_giao (470). */
export const canLyDoGiao = (the, moi) =>
  (!!the.ngay_giao && (moi.ngay || '') !== the.ngay_giao) || (!!the.gio_giao && (moi.gio || '') !== gio5(the.gio_giao));

/** Thân PUT /ban-ghi/:id/lich-giao */
export const thanLichGiao = (moi, lyDo = '') => ({
  ngay_giao: moi.ngay || null, gio_giao: gio5(moi.gio) || null, ...(lyDo.trim() && { ly_do: lyDo.trim() }),
});

/** Mức sự cố: [mã, chữ ngắn, ai được báo] — khớp bao_tin_su_co (471). */
export const MUC_SU_CO = [
  ['tai_cho', 'Xử lý tại chỗ', 'báo điều phối'],
  ['anh_huong', 'Ảnh hưởng ngày hoặc tiền', 'báo điều phối và Sale'],
  ['thieu_hang', 'Thiếu / sai hàng', 'báo điều phối, Sale và xưởng'],
];
export const tenMucSuCo = (ma) => MUC_SU_CO.find(([m]) => m === ma)?.[1] || '';

/** Loại phát sinh "Sự cố…" trên thẻ Lắp đặt thì ghi qua đường báo sự cố (cùng điều kiện trigger 471). */
export const laSuCo = (moduleMa, tenLoai) => moduleMa === 'ldvc' && /^Sự cố/.test(tenLoai || '');
