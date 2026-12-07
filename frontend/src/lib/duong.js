/**
 * Đường dẫn trang theo tiếng Anh. Bảng dưới đổi link CŨ (tiếng Việt: email, thông báo, link do DB / trợ lý AI tạo trước đây)
 * sang đường mới — mở link cũ vẫn tới đúng trang.
 */
const DUONG_CU = [   // dài trước, ngắn sau
  ['/du-an/phat-sinh', '/projects/changes'],
  ['/du-an/viec', '/projects/tasks'],
  ['/du-an/han', '/projects/deadlines'],
  ['/du-an', '/projects'],
  ['/thung-rac', '/trash'],
  ['/mua-hang', '/purchasing'],
  ['/kho', '/inventory'],
  ['/m/marketing/mang-xa-hoi', '/modules/marketing/social'],
  ['/m', '/modules'],
  ['/nhan-vien/them', '/employees/new'],
  ['/nhan-vien', '/employees'],
  ['/dang-nhap', '/login'],
  ['/dang-ky', '/signup'],
  ['/quen-mat-khau', '/forgot-password'],
  ['/dat-lai-mat-khau', '/reset-password'],
  ['/doi-mat-khau', '/change-password'],
  ['/tong-quan', '/dashboard'],
  ['/chuc-danh', '/job-titles'],
  ['/to-chuc', '/organization'],
  ['/phan-quyen', '/roles'],
  ['/nhat-ky', '/audit-log'],
  ['/cau-hinh', '/settings'],
  ['/thue', '/tax'],
  ['/nghi-phep', '/leave'],
  ['/bang-luong', '/payroll'],
  ['/lich-lam-viec', '/calendar'],
  ['/quy-trinh', '/workflows'],
  ['/ket-noi', '/integrations/claude'],
  ['/bao-cao-ngay', '/daily-reports'],
];
// đoạn con của trang phân hệ /modules/<mã>/<đoạn> (mã phân hệ là mã dữ liệu, giữ nguyên)
const DOAN_CU = { 'phat-sinh': 'changes', 'giao-viec': 'tasks', 'lich-hen': 'events', 'khong-nguoi-giu': 'unassigned',
  'lich-lap': 'schedule', 'dieu-phoi': 'dispatch', 'ke-hoach': 'plan', tuan: 'week' };
const THAM_CU = { tab_the: 'card_tab', cua_toi: 'mine', hen: 'appointment', sang_deal: 'to_deal', vai: 'role', thang: 'month', tu: 'from', den: 'to',
  phan: 'section', nv: 'employee', khu_vuc: 'area', tiep: 'next', mo: 'record', che: 'view', kenh: 'channel', muc: 'tab', ht: 'conversation', fb: 'session', zl: 'session', fb_loi: 'error', zl_loi: 'error' };
const GIA_TRI_CU = {
  view: { ds: 'list', hoat_dong: 'activity' },
  tab: { nhan_tin: 'inbox', danh_ba: 'contacts', tu_dong: 'automation', cai_dat: 'settings' },
};

/** Link cũ → link mới (đường + tham số); không phải link cũ thì null. */
export function doiDuongCu(pathname, search = '') {
  let d = DUONG_CU.find(([cu]) => pathname === cu || pathname.startsWith(`${cu}/`));
  const m = !d && pathname.match(/^(\/modules\/[^/]+\/)([^/]+)/);
  if (m && DOAN_CU[m[2]]) d = [m[0], m[1] + DOAN_CU[m[2]]];
  if (!d) return null;
  const tham = new URLSearchParams();
  for (const [k, v] of new URLSearchParams(search)) {
    const kMoi = THAM_CU[k] || k;
    tham.set(kMoi, GIA_TRI_CU[kMoi]?.[v] || (k === 'tiep' ? (doiDuongCu(...v.split('?')) || v) : v));
    if (k === 'zl' || k === 'zl_loi') tham.set('channel', 'zalo');
  }
  const q = tham.toString();
  return `${d[1]}${pathname.slice(d[0].length)}${q ? `?${q}` : ''}`;
}
