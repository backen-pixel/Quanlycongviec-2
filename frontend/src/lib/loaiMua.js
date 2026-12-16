/**
 * Phân loại dòng báo giá cần mua — BẢN SAO của hàm SQL loai_mua_ngoai (database/299_thu_mua_tu_bao_gia.sql).
 * Dùng để xem trước danh sách thu mua trong hộp Nhập báo giá Excel (chưa lưu gì). Đổi luật thì đổi CẢ HAI chỗ; loaiMua.test.js
 * giữ cùng ví dụ với database/tests/299_thu_mua_tu_bao_gia.test.sql.
 * → 'phu_kien' | 'da' | 'kinh' | 'thiet_bi' | null
 */
const CHU = 'a-zà-ỹđ';
const RIENG = (tu) => new RegExp(`(^|[^${CHU}])(${tu})([^${CHU}]|$)`);
const thuong = (x) => String(x ?? '').normalize('NFC').toLowerCase();

export function loaiMua(nhom, ten, nhomHang = null) {
  const t = thuong(ten).trim();
  const n = thuong([nhom, nhomHang].filter((x) => x != null).join(' '));
  const ca = thuong([nhom, nhomHang, ten].filter((x) => x != null).join(' '));
  if (/^(phí|chiết khấu|giảm giá|khuyến mãi|lắp đặt|vận chuyển|công lắp|nhân công)/.test(t)) return null;
  if (/(phụ kiện|phu kien)/.test(n)) return 'phu_kien';
  if (/(thiết bị|thiet bi)/.test(n)) return 'thiet_bi';
  if (RIENG('đá').test(ca)) return 'da';
  if (RIENG('kính|gương').test(ca) && !/kính (chào|gửi|mời)/.test(t)) return 'kinh';
  if (/(phụ kiện|phu kien)/.test(t)) return 'phu_kien';
  if (/(bếp từ|bếp ga|bếp gas|bếp điện|hút mùi|chậu rửa|vòi rửa|lò nướng|lò vi sóng|máy rửa bát|máy rửa chén)/.test(t)) return 'thiet_bi';
  return null;
}

/** Dòng cần mua trong danh sách dòng xem trước (bỏ dòng không tên / số lượng 0, như hàm SQL). */
export const dsCanMua = (ds) => (ds || [])
  .map((d, i) => ({ ...d, i, loai: loaiMua(d.nhom, d.ten) }))
  .filter((d) => d.loai && Number(d.so_luong) > 0 && String(d.ten || '').trim());
