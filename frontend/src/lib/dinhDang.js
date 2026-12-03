// Màu huy hiệu theo DESIGN.md §Status Badges: nền nhạt + chữ đậm + viền
const XANH = 'bg-[#ecfdf5] text-[#065f46] border-[#a7f3d0]';
const VANG = 'bg-[#fffbeb] text-[#92400e] border-[#fde68a]';
const DO = 'bg-[#fef2f2] text-[#991b1b] border-[#fecaca]';
const XAM = 'bg-slate-100 text-slate-600 border-slate-200';

export const TRANG_THAI = {
  thu_viec: { nhan: 'Thử việc', mau: VANG },
  chinh_thuc: { nhan: 'Chính thức', mau: XANH },
  nghi_viec: { nhan: 'Nghỉ việc', mau: DO },
};

export const VAI_TRO = {
  quan_tri: { nhan: 'Quản trị', moTa: 'Toàn quyền công ty', mau: 'bg-navy-900 text-white border-navy-900' },
  nhan_su: { nhan: 'Nhân sự', moTa: 'Thêm, sửa nhân viên, xem thông tin riêng', mau: 'bg-accent-50 text-accent-700 border-blue-200' },
  nhan_vien: { nhan: 'Nhân viên', moTa: 'Xem hồ sơ đồng nghiệp (theo phạm vi được cấp)', mau: XAM },
};

/** Phạm vi của một ô ma trận quyền (vai_tro_quyen.pham_vi), hẹp → rộng = cấp quản lý (020):
 *  Nhân viên < Quản lý nhóm < Quản lý khu vực (trong phòng ban) < Quản lý phòng ban < Quản lý công ty. */
export const PHAM_VI = [
  ['ca_nhan', 'Chỉ bản thân'],
  ['tham_gia', 'Nhóm mình quản lý'],
  ['khu_vuc', 'Khu vực mình (trong phòng ban)'],
  ['phong_ban', 'Cả phòng ban'],
  ['cong_ty', 'Toàn công ty'],
];
export const tenPhamVi = (ma) => PHAM_VI.find(([m]) => m === ma)?.[1] || ma;

/** '2026-10-12' → '12/10/2026' */
export function ngayVN(iso) {
  if (!iso) return '—';
  const [y, m, d] = String(iso).slice(0, 10).split('-');
  return `${d}/${m}/${y}`;
}

// QUY ƯỚC: mọi ngày hiển thị dạng dd/mm/yyyy, giờ HH:mm (24h). Không dùng toLocaleString cho ngày — mỗi máy ra một kiểu.
const hai = (n) => String(n).padStart(2, '0');
/** Thời điểm (timestamp) → 'dd/mm/yyyy' theo giờ máy người dùng. */
export function ngayCuaLuc(s) {
  if (!s) return '—';
  const d = s instanceof Date ? s : new Date(s);
  return `${hai(d.getDate())}/${hai(d.getMonth() + 1)}/${d.getFullYear()}`;
}
/** Thời điểm → 'HH:mm' */
export function gioCuaLuc(s) {
  if (!s) return '';
  const d = s instanceof Date ? s : new Date(s);
  return `${hai(d.getHours())}:${hai(d.getMinutes())}`;
}
/** Thời điểm → 'HH:mm dd/mm/yyyy' */
export const gioNgayVN = (s) => (s ? `${gioCuaLuc(s)} ${ngayCuaLuc(s)}` : '—');
const THU = ['Chủ nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'];
/** Thời điểm → 'Thứ Hai, dd/mm/yyyy' */
export const thuNgayVN = (s) => { const d = new Date(s); return `${THU[d.getDay()]}, ${ngayCuaLuc(d)}`; };

export function homNay() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/** Thâm niên từ ngày vào đến ngày nghỉ (hoặc hôm nay): "3 năm 7 tháng" */
export function thamNien(tu, den) {
  if (!tu) return '';
  const a = new Date(tu), b = den ? new Date(den) : new Date();
  const thang = (b.getFullYear() - a.getFullYear()) * 12 + b.getMonth() - a.getMonth() - (b.getDate() < a.getDate() ? 1 : 0);
  if (thang < 1) return 'dưới 1 tháng';
  const n = Math.floor(thang / 12), t = thang % 12;
  return [n && `${n} năm`, t && `${t} tháng`].filter(Boolean).join(' ');
}

/** Câu lỗi máy chủ có số tiền dạng to_char 'FM999G999…' (nhóm nghìn bằng dấu phẩy kiểu Anh, vd "còn 2,000,000 đ") → dấu chấm kiểu Việt.
 *  Chỉ đổi số đứng ngay trước "đ" để không đụng phần chữ khác. */
export const tienTrongCauVN = (cau) => (typeof cau === 'string' ? cau.replace(/\b\d{1,3}(?:,\d{3})+(?=\s*đ)/g, (x) => x.replaceAll(',', '.')) : cau);

export function tienVN(so) {
  return so == null ? '—' : `${Number(so).toLocaleString('vi-VN')} đ`;
}

export function chuCaiDau(ten) {
  const t = String(ten || '').trim().split(/\s+/);
  return ((t.length > 1 ? t[0][0] : '') + (t.at(-1)?.[0] || '')).toUpperCase();
}

/** Số gõ kiểu Việt → chuỗi số chuẩn: chấm ngăn nghìn (bỏ), phẩy thập phân (phẩy cuối cùng). "3.000.000" → "3000000", "5,175" → "5.175". */
export function docSoVN(t) {
  const x = String(t).replace(/\./g, '').replace(/[^\d,]/g, '');
  const i = x.lastIndexOf(',');
  return i < 0 ? x : `${x.slice(0, i).replace(/,/g, '')}.${x.slice(i + 1)}`;
}
