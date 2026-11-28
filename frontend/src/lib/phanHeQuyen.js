// 276: phân hệ để xếp nhóm vai trò + lọc ma trận quyền ở trang Phân quyền & Vai trò. Chỉ là cách hiển thị, không đổi quyền.
export const PHAN_HE = [['chung', 'Chung'], ['nhan_su', 'Nhân sự'], ['crm', 'CRM'], ['marketing', 'Marketing'], ['san_xuat', 'Sản xuất'],
  ['ldvc', 'Lắp đặt – VC'], ['thu_mua', 'Thu mua – Kho'], ['ke_toan', 'Kế toán']];

// quyền cấp công ty (không gắn module) xếp theo tiền tố mã
const TIEN_TO = { nhan_vien: 'nhan_su', nghi_phep: 'nhan_su', luong: 'nhan_su', to_chuc: 'nhan_su', nhat_ky: 'nhan_su',
  hang_hoa: 'crm', ket_noi_kenh: 'marketing', thu_mua: 'thu_mua', kho: 'thu_mua', ke_toan: 'ke_toan' };
const MODULE = { crm: 'crm', marketing: 'marketing', san_xuat: 'san_xuat', ldvc: 'ldvc' };

/** phân hệ của một quyền { ma, module } — module khác (sự kiện, kế hoạch…) và quyền lạ vào "chung" */
export const phanHeQuyen = (q) => (q.module ? MODULE[q.module] : TIEN_TO[q.ma.split('.')[0]]) || 'chung';
/** phân hệ của vai trò: chưa đặt = Chung */
export const phanHeVaiTro = (v) => v.phan_he || 'chung';
