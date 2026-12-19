import { useLocation } from 'react-router-dom';
import {
  AlarmClock, ArrowLeftRight, BarChart3, Boxes, Briefcase, CalendarCheck, CalendarDays, CalendarOff, CalendarRange, ClipboardList, Contact, Factory, FileText, GraduationCap, Handshake, History,
  Landmark, LayoutDashboard, ClipboardCheck, LogIn, Megaphone, Network, Package, Receipt, Settings, Share2, ShieldCheck, ShoppingCart, Store,
  Trophy, Truck, UserPlus, UserX, Users, Wallet, Workflow,
  Trash2,
} from 'lucide-react';
import { useAuth } from './auth';
import { useModules, useModulesNhieu } from './module';

/**
 * Phân hệ = một "ứng dụng" riêng: có thanh bên, nút dưới đáy (điện thoại) của riêng nó.
 * Phân hệ đang mở suy ra từ URL (mỗi phân hệ sở hữu một nhóm đường dẫn) — không nhớ trạng thái ở đâu khác.
 * muc.chinh = hiện trên thanh nút dưới đáy điện thoại (tối đa 3).
 */
const NHAN_SU = {
  ma: 'nhan_su', ten: 'Nhân sự', icon: Users, mau: 'xanh', vao: '/employees',
  duong: ['/employees', '/job-titles', '/organization', '/leave', '/calendar', '/daily-reports', '/payroll', '/tax'],
  nhom: [
    { ten: 'Hồ sơ nhân sự', muc: [
      { to: '/employees', nhan: 'Danh sách nhân viên', icon: Users, end: true, chinh: true, nhanNgan: 'Nhân viên' },
      { to: '/employees/new', nhan: 'Thêm mới nhân sự', icon: UserPlus, quyen: 'nhan_vien.them' },
      { to: '/job-titles', nhan: 'Danh mục chức danh', icon: ClipboardList },
      { to: '/organization', nhan: 'Sơ đồ tổ chức', icon: Network },
    ] },
    { ten: 'Nghỉ phép & lịch', muc: [
      { to: '/leave', nhan: 'Nghỉ phép', icon: CalendarOff, chinh: true },
      { to: '/calendar', nhan: 'Lịch làm việc & Ngày lễ', icon: CalendarDays },
      { to: '/daily-reports', nhan: 'Báo cáo hằng ngày', icon: CalendarCheck },
      { nhan: 'Chấm công', icon: ClipboardList, sapCo: true },
    ] },
    { ten: 'Lương & thuế', muc: [
      { to: '/payroll', nhan: 'Bảng lương & phiếu lương', icon: Wallet, chinh: true, nhanNgan: 'Lương' },
      { to: '/tax', nhan: 'Thuế, BH & Lương vùng', icon: Receipt },
    ] },
  ],
};
// 264: Thu mua – Kho — hiện khi có quyền xem thu mua hoặc kho ở công ty đang chọn
const THU_MUA_KHO = {
  ma: 'thu_mua_kho', ten: 'Thu mua – Kho', icon: ShoppingCart, mau: 'vang', vao: '/purchasing',
  duong: ['/purchasing', '/inventory'],
  nhom: [
    { ten: 'Thu mua', muc: [{ to: '/purchasing', nhan: 'Mua hàng', icon: ShoppingCart, quyen: 'thu_mua.xem', chinh: true }] },
    { ten: 'Kho', muc: [{ to: '/inventory', nhan: 'Kho', icon: Package, quyen: 'kho.xem', chinh: true }] },
  ],
};
// 561: Kế toán (docs/35 Lô 1) — hiện khi có "Xem giá trị tiền" CRM ở công ty đang chọn; mỗi deal SQL lọc lại
const KE_TOAN = {
  ma: 'ke_toan', ten: 'Kế toán', icon: Landmark, mau: 'xanh', vao: '/ke-toan', duong: ['/ke-toan'],
  nhom: [{ ten: 'Kế toán', muc: [{ to: '/ke-toan', nhan: 'Kế toán', icon: Landmark, quyen: 'crm.xem_nhay_cam', chinh: true }] }],
};
// Kiến thức: bài học video hướng dẫn dùng phần mềm — ai đăng nhập cũng xem được
const KIEN_THUC = {
  ma: 'kien_thuc', ten: 'Kiến thức', icon: GraduationCap, mau: 'xanh', vao: '/kien-thuc', duong: ['/kien-thuc'],
  nhom: [{ ten: 'Kiến thức', muc: [{ to: '/kien-thuc', nhan: 'Bài học video', icon: GraduationCap, chinh: true, nhanNgan: 'Bài học' }] }],
};
const HE_THONG = {
  ma: 'he_thong', ten: 'Hệ thống', icon: ShieldCheck, mau: 'tim', vao: '/roles',
  duong: ['/roles', '/audit-log', '/trash', '/settings', '/workflows', '/signup'],
  nhom: [
    { ten: 'Bảo mật', muc: [
      { to: '/roles', nhan: 'Phân quyền & Vai trò', icon: ShieldCheck, chinh: true, nhanNgan: 'Phân quyền' },
      { to: '/audit-log', nhan: 'Nhật ký truy cập', icon: History, quyen: 'nhat_ky.xem', chinh: true, nhanNgan: 'Nhật ký' },
      { to: '/trash', nhan: 'Thùng rác', icon: Trash2 },   // 297: chỉ quản trị HST xem được (hàm SQL chặn)
    ] },
    { ten: 'Cấu hình', muc: [
      { to: '/settings', nhan: 'Cấu hình công ty', icon: Settings, chinh: true, nhanNgan: 'Cấu hình' },
      { to: '/workflows', nhan: 'Quy trình liên module', icon: Workflow },
    ] },
    { ten: 'Tài khoản', muc: [
      { to: '/signup', nhan: 'Đăng ký Workspace mới', icon: Store },
      { nhan: 'Đổi tài khoản', icon: LogIn, dangXuat: true },
    ] },
  ],
};
// Biểu tượng module nghiệp vụ có sẵn; module tự tạo dùng Boxes.
export const ICON_MODULE = { marketing: Megaphone, crm: Handshake, san_xuat: Factory, ldvc: Truck,
  khong_gian_chung: ArrowLeftRight, su_kien: CalendarDays, ke_hoach: ClipboardList };
const KIEU_XEM = ['overview', 'kanban', 'list', 'activity', 'lich'];
const KIEU_CU = { ds: 'list', hoat_dong: 'activity' };   // giá trị đã lưu trong trình duyệt từ trước
export const SAP_CO = [
  { ten: 'Kho & Chuỗi cung ứng', icon: Boxes },
];

/** Kiểu xem của trang module: ?view= trên URL, không có thì lần chọn trước (localStorage), mặc định Kanban. */
export function cheHienTai(ma, search) {
  const p = new URLSearchParams(search).get('view');
  if (KIEU_XEM.includes(p)) return p;
  try { const v = localStorage.getItem(`module.che.${ma}`); return KIEU_CU[v] || (KIEU_XEM.includes(v) ? v : 'kanban'); } catch { return 'kanban'; }
}

const thuoc = (path, ph) => ph.duong.some((p) => path === p || path.startsWith(`${p}/`));

/** 265 (docs/19): phân hệ Dự án — "ứng dụng" tổng ERP: điều hành chuỗi deal → Sản xuất → Lắp đặt. Dự án = deal gốc + thẻ liên kết, không bảng riêng.
 *  Hiện khi công ty có ≥ 1 module ERP mình xem được; mục vào module mở phân hệ của module đó (xưởng là công ty khác chỉ thấy Sản xuất). */
export const MODULE_DU_AN = ['crm', 'san_xuat', 'ldvc'];
const duong = (ma, sau = '') => `/modules/${ma}${sau}`;
function duAn(dsModule) {
  const co = (ma) => dsModule.find((m) => m.ma === ma);
  if (!MODULE_DU_AN.some(co)) return [];
  // C-37: không xem được CRM (xưởng / đội lắp) → trang Tổng quan dự án trống với họ; vào thẳng Sản xuất (Lắp đặt), thanh đáy: Sản xuất · Kế hoạch · Việc
  const ban = !!co('crm');
  return [{
    ma: 'du_an', ten: 'Dự án', icon: Briefcase, mau: 'tim', vao: ban ? '/projects' : duong(co('san_xuat') ? 'san_xuat' : 'ldvc'), duong: ['/projects'],
    nhom: [
      { ten: 'Dự án', muc: [{ to: '/projects', nhan: 'Tổng quan dự án', icon: LayoutDashboard, end: true, chinh: ban, nhanNgan: 'Tổng quan' },   // 266
        { to: '/projects/changes', nhan: 'Quản lý phát sinh', icon: ClipboardList, chinh: ban, nhanNgan: 'Phát sinh' },
        { to: '/projects/tasks', nhan: ban ? 'Việc theo vai' : 'Việc của tôi', icon: ClipboardCheck, chinh: !ban, nhanNgan: 'Việc' },
        { to: '/projects/deadlines', nhan: 'Hạn', icon: AlarmClock, nhanNgan: 'Hạn' }] },   // 420: của tôi / tôi giao / tôi giám sát
      ...(co('crm') ? [{ ten: 'CRM', muc: [{ to: duong('crm'), nhan: co('crm').ten, icon: Handshake, chinh: true, nhanNgan: 'CRM' },
        { to: duong('crm', '/settings'), nhan: 'Cài đặt CRM', icon: Settings }] }] : []),
      ...(co('san_xuat') ? [{ ten: 'Sản xuất', muc: [{ to: duong('san_xuat'), nhan: co('san_xuat').ten, icon: Factory, chinh: true, nhanNgan: 'Sản xuất' },
        { to: duong('san_xuat', '/plan'), nhan: 'Kế hoạch sản xuất', icon: CalendarRange, chinh: !ban, nhanNgan: 'Kế hoạch' },   // 272
        { to: duong('san_xuat', '/settings'), nhan: 'Cài đặt Sản xuất', icon: Settings }] }] : []),
      ...(co('ldvc') ? [{ ten: 'Lắp đặt – Vận chuyển', muc: [{ to: duong('ldvc'), nhan: co('ldvc').ten, icon: Truck },
        { to: duong('ldvc', '/schedule'), nhan: 'Lịch lắp tuần', icon: CalendarDays },
        { to: duong('ldvc', '/dispatch'), nhan: 'Bảng điều phối đội', icon: Users },   // 5.9
        { to: duong('ldvc', '/settings'), nhan: `Cài đặt ${co('ldvc').ten}`, icon: Settings }] }] : []),
      // docs/22 mục 1a: Dự án là cửa vào mọi phần ERP — gom lối vào Mua hàng / Kho (lọc theo quyền thu_mua.xem / kho.xem ở usePhanHe);
      //   phân hệ Thu mua – Kho riêng (264) vẫn giữ cho người chỉ làm kho, bấm mục ở đây là sang phân hệ đó
      { ten: THU_MUA_KHO.ten, muc: THU_MUA_KHO.nhom.flatMap((n) => n.muc.map((m) => ({ ...m, chinh: false }))) },
      { ten: 'Kế toán', muc: [{ to: '/ke-toan', nhan: 'Kế toán', icon: Landmark, quyen: 'crm.xem_nhay_cam' }] },   // 561
    ],
  }];
}

/** Danh sách phân hệ mình dùng được + phân hệ đang mở (theo URL; null = App Hub). */
export function usePhanHe() {
  const { toi, congTyChon, congTyChung, coQuyen, laQuanTriHst } = useAuth();
  const { pathname } = useLocation();
  // Marketing (khối chung) luôn đứng đầu nếu xem được đơn vị Marketing chung; sau đó là module của công ty đã chọn
  const chung = congTyChung && congTyChung.id !== congTyChon?.id ? congTyChung : null;
  const mkt = (useModules(chung?.id) || []).filter((m) => m.ma === 'marketing' && coQuyen('marketing.xem', chung.id));
  const dsModule = [...mkt, ...(useModules(congTyChon?.id) || []).filter((m) => !mkt.some((x) => x.ma === m.ma) && coQuyen(`${m.ma}.xem`, congTyChon?.id))];
  // Công ty đang chọn không có CRM (vd chỉ thuộc khối Sản xuất) → vẫn MỘT mục CRM, không tách theo công ty: vào CRM của công ty
  // đầu tiên cùng HST mình xem được, trang module tự đổi công ty theo ?company= (lead Marketing chuyển sang CRM công ty sở hữu Trang);
  // muốn công ty khác thì đổi ở ô công ty trên thanh đầu
  const khac = (toi?.cong_ty || []).filter((c) => c.loai !== 'chung' && c.id !== congTyChon?.id && c.he_sinh_thai_id === congTyChon?.he_sinh_thai_id);
  const modKhac = useModulesNhieu(khac.map((c) => c.id));
  const crmKhac = dsModule.some((m) => m.ma === 'crm') ? [] : khac.flatMap((c) => {
    const m = (modKhac[c.id] || []).find((x) => x.ma === 'crm');
    return m && coQuyen('crm.xem', c.id) ? [{ m, c }] : [];
  }).slice(0, 1);
  const loc = (ph) => ({ ...ph, nhom: ph.nhom.map((n) => ({ ...n, muc: n.muc.filter((m) => !m.quyen || coQuyen(m.quyen)) })).filter((n) => n.muc.length) });
  const ds = [
    loc(NHAN_SU),
    ...duAn(dsModule).map(loc),
    ...dsModule.map((m) => ({
      ma: `m:${m.ma}`, maModule: m.ma, ten: m.ten, icon: ICON_MODULE[m.ma] || Boxes, mau: m.mau,
      vao: `/modules/${m.ma}`, duong: [`/modules/${m.ma}`],
      nhom: [
        // kiểu xem (Kanban / danh sách / hoạt động) đổi ngay trên trang module, không đặt ở menu
        { ten: 'Công việc', muc: [
          // CRM như QLCV1: Dashboard riêng trên menu; Kanban / Danh sách là trang module
          ...(m.ma === 'crm' ? [{ to: `/modules/${m.ma}/dashboard`, nhan: 'Tổng quan', icon: LayoutDashboard, chinh: true }] : []),
          { to: `/modules/${m.ma}`, nhan: m.ten, icon: ICON_MODULE[m.ma] || Boxes, end: true, chinh: true },
          ...(m.ma === 'crm' ? [{ to: `/modules/${m.ma}/customers`, nhan: 'Khách hàng', icon: Contact },
            { to: '/modules/crm/tasks', nhan: 'Giao việc', icon: ClipboardCheck },   // 255
            { to: '/modules/crm/events', nhan: 'Sự kiện', icon: CalendarDays },   // 256: như QLCV1 Sự kiện + Lịch lắp đặt; Quản lý phát sinh → phân hệ Dự án (265)
            ...(laQuanTriHst(congTyChon?.he_sinh_thai_id) ? [{ to: '/modules/crm/unassigned', nhan: 'Deal không người giữ', icon: UserX }] : [])] : []),   // 487
          ...(m.ma === 'ke_hoach' ? [{ to: '/modules/ke_hoach/week', nhan: 'Bảng tuần', icon: CalendarCheck }] : []),   // như QLCV1 Sheet tuần
          ...(m.ma === 'ldvc' ? [{ to: '/modules/ldvc/schedule', nhan: 'Lịch lắp tuần', icon: CalendarDays },   // 262
            { to: '/modules/ldvc/dispatch', nhan: 'Bảng điều phối đội', icon: Users }] : []),   // 5.9
          // 272; C-37: thanh đáy điện thoại của xưởng cố định Sản xuất · Kế hoạch · Việc của tôi
          ...(m.ma === 'san_xuat' ? [{ to: '/modules/san_xuat/plan', nhan: 'Kế hoạch sản xuất', icon: CalendarRange, chinh: true, nhanNgan: 'Kế hoạch' },
            { to: '/projects/tasks', nhan: 'Việc của tôi', icon: ClipboardCheck, chinh: true, nhanNgan: 'Việc' }] : []),
          // G18: xưởng / đội lắp vào thẳng phần này (C-37), menu ở đây trước chưa có lối sang trang Hạn (ai đăng nhập cũng mở được, hàm SQL lọc thẻ)
          ...(['san_xuat', 'ldvc'].includes(m.ma) ? [{ to: '/projects/deadlines', nhan: 'Hạn', icon: AlarmClock }] : []),
        ] },
        ...(m.ma === 'crm' ? [
          { ten: 'Bán hàng', muc: [
            { to: '/modules/crm/quotes', nhan: 'Báo giá', icon: FileText },
            { to: '/modules/crm/orders', nhan: 'Đơn hàng', icon: ShoppingCart },
            { to: '/modules/crm/invoices', nhan: 'Hoá đơn', icon: Receipt },
            { to: '/modules/crm/debts', nhan: 'Công nợ', icon: Wallet },
          ] },
          { ten: 'Danh mục', muc: [{ to: '/modules/crm/products', nhan: 'Hàng hoá', icon: Package }] },
          { ten: 'Báo cáo', muc: [{ to: `/modules/${m.ma}/reports`, nhan: 'Báo cáo', icon: BarChart3, chinh: true },
            { to: `/modules/${m.ma}/kpi`, nhan: 'KPI', icon: Trophy },
            { to: `/modules/${m.ma}/watch`, nhan: 'Theo dõi hạn & chăm sóc', icon: AlarmClock, nhanNgan: 'Theo dõi' }] },
          { ten: 'Cài đặt', muc: [{ to: `/modules/${m.ma}/settings`, nhan: 'Cài đặt CRM', icon: Settings }] },
        ] : []),
        // 262: Sản xuất / Lắp đặt — trang cài đặt (hạn theo ngày lắp, bàn giao & đồng bộ, người mặc định, việc mẫu…)
        ...(['san_xuat', 'ldvc'].includes(m.ma) ? [{ ten: 'Cài đặt', muc: [{ to: `/modules/${m.ma}/settings`, nhan: `Cài đặt ${m.ten}`, icon: Settings }] }] : []),
        // Marketing (khối chung): trang nối Facebook / Zalo lấy lead về
        ...(m.ma === 'marketing' ? [{ ten: 'Kênh', muc: [{ to: '/modules/marketing/social', nhan: 'Mạng xã hội', icon: Share2 }] }] : []),
      ],
    })),
    ...crmKhac.map(({ m, c }) => {
      const vao = `/modules/crm?company=${c.id}`;
      return { ma: 'm:crm', maModule: 'crm', ten: m.ten, icon: ICON_MODULE.crm, mau: m.mau, vao, duong: ['/modules/crm'],
        nhom: [{ ten: 'Công việc', muc: [{ to: vao, nhan: m.ten, icon: ICON_MODULE.crm, end: true, chinh: true }] }] };
    }),
    ...[loc(THU_MUA_KHO), loc(KE_TOAN)].filter((ph) => ph.nhom.length),
    loc(KIEN_THUC),
    loc(HE_THONG),
  ];
  return { ds, hienTai: ds.find((ph) => thuoc(pathname, ph)) || null };
}
