import { Bell, Boxes, Factory, GitBranch, Handshake, Hourglass, Megaphone, PencilLine, ShieldCheck, StickyNote, Truck } from 'lucide-react';

/** Màu module (module.mau) → lớp Tailwind. Viết đủ tên lớp để Tailwind quét được. */
export const MAU = {
  xanh: { dam: 'bg-blue-600', nhat: 'bg-blue-50', chu: 'text-blue-700', vien: 'border-blue-400', hex: '#2563eb' },
  cam: { dam: 'bg-orange-500', nhat: 'bg-orange-50', chu: 'text-orange-700', vien: 'border-orange-400', hex: '#f97316' },
  luc: { dam: 'bg-emerald-600', nhat: 'bg-emerald-50', chu: 'text-emerald-700', vien: 'border-emerald-400', hex: '#059669' },
  tim: { dam: 'bg-violet-600', nhat: 'bg-violet-50', chu: 'text-violet-700', vien: 'border-violet-400', hex: '#7c3aed' },
  hong: { dam: 'bg-pink-600', nhat: 'bg-pink-50', chu: 'text-pink-700', vien: 'border-pink-400', hex: '#db2777' },
  xam: { dam: 'bg-slate-600', nhat: 'bg-slate-100', chu: 'text-slate-700', vien: 'border-slate-400', hex: '#475569' },
};
export const TEN_MAU = { xanh: 'Xanh dương', cam: 'Cam', luc: 'Xanh lá', tim: 'Tím', hong: 'Hồng', xam: 'Xám' };

export const ICON_MODULE = { marketing: Megaphone, crm: Handshake, san_xuat: Factory, ldvc: Truck };
export const iconModule = (m) => ICON_MODULE[m?.ma] || Boxes;

/** Nút logic (không phải module). */
export const NUT_LOGIC = {
  re_nhanh: { ten: 'Điều kiện', moTa: 'Rẽ nhánh: nếu… thì…', icon: GitBranch, mau: 'bg-amber-500', vien: 'border-amber-400' },
  duyet: { ten: 'Duyệt', moTa: 'Chờ người có vai trò bấm duyệt', icon: ShieldCheck, mau: 'bg-violet-600', vien: 'border-violet-400' },
  thong_bao: { ten: 'Thông báo', moTa: 'Báo trong app, kèm email', icon: Bell, mau: 'bg-sky-500', vien: 'border-sky-400' },
  cho: { ten: 'Chờ / hẹn giờ', moTa: 'Đợi rồi chạy tiếp, nhắc trước hạn', icon: Hourglass, mau: 'bg-teal-500', vien: 'border-teal-400' },
  cap_nhat: { ten: 'Cập nhật việc', moTa: 'Đổi ưu tiên, hạn, người phụ trách', icon: PencilLine, mau: 'bg-indigo-500', vien: 'border-indigo-400' },
  ghi_chu: { ten: 'Ghi chú', moTa: 'Giấy note chú thích, không chạy', icon: StickyNote, mau: 'bg-yellow-400', vien: 'border-yellow-400' },
};

/** Kết quả một bước trong nhật ký chạy (luong_nhat_ky.ket_qua): nhãn + lớp màu. */
export const KET_QUA_CHAY = {
  xong: ['Xong', 'bg-emerald-50 text-emerald-700'], cho: ['Đang chờ', 'bg-violet-50 text-violet-700'],
  loi: ['Lỗi', 'bg-rose-50 text-rose-700'], bo_qua: ['Bỏ qua', 'bg-slate-100 text-slate-600'],
};
export const tenLoaiNut = (loai) => (loai === 'module' ? 'Bàn giao module' : NUT_LOGIC[loai]?.ten || loai);

export const GIAY_NOTE = {
  vang: 'bg-yellow-100 border-yellow-300', hong: 'bg-pink-100 border-pink-300',
  xanh: 'bg-sky-100 border-sky-300', luc: 'bg-emerald-100 border-emerald-300',
};

export const LOAI_BUOC = { bat_dau: 'Bắt đầu', thuong: 'Giai đoạn', thang: 'Hoàn thành', huy: 'Huỷ / thua' };
export const CHAM_BUOC = { bat_dau: 'bg-blue-500', thuong: 'bg-slate-400', thang: 'bg-emerald-500', huy: 'bg-rose-400' };

/** Trường so được trong nút Điều kiện (khớp luong_truong() trong DB). kieu: chu | so | ngay | uu_tien. */
export const TRUONG = [
  ['gia_tri', 'Giá trị (đ)', 'so'], ['uu_tien', 'Ưu tiên', 'uu_tien'], ['han_chot', 'Hạn chót', 'ngay'],
  ['giai_doan', 'Giai đoạn', 'chu'], ['tieu_de', 'Tiêu đề', 'chu'], ['mo_ta', 'Mô tả', 'chu'],
  ['phu_trach', 'Người phụ trách', 'chu'], ['nguoi_tao', 'Người tạo', 'chu'], ['phong_ban', 'Phòng ban', 'chu'],
  ['khu_vuc', 'Khu vực', 'chu'], ['cong_ty', 'Công ty', 'chu'], ['so', 'Số thứ tự', 'so'],
];
/** Phép so: [mã, nhãn, áp cho kiểu nào, có cần giá trị]. */
export const PHEP = [
  ['=', 'bằng', ['chu', 'so', 'ngay', 'uu_tien'], true], ['!=', 'khác', ['chu', 'so', 'ngay', 'uu_tien'], true],
  ['>', 'lớn hơn', ['so'], true], ['<', 'nhỏ hơn', ['so'], true],
  ['>', 'sau ngày', ['ngay'], true], ['<', 'trước ngày', ['ngay'], true],
  ['chua', 'có chứa', ['chu'], true], ['khong_chua', 'không chứa', ['chu'], true],
  ['con_duoi_ngay', 'còn ≤ N ngày tới hạn', ['ngay'], true], ['qua_han', 'đã quá hạn', ['ngay'], false],
  ['trong', 'trống', ['chu', 'so', 'ngay'], false], ['khong_trong', 'không trống', ['chu', 'so', 'ngay'], false],
];
export const UU_TIEN_LUONG = [['thap', 'Thấp'], ['thuong', 'Thường'], ['cao', 'Cao']];
export const kieuTruong = (t) => TRUONG.find((x) => x[0] === t)?.[2] || 'chu';
export const tenTruong = (t) => TRUONG.find((x) => x[0] === t)?.[1] || t || '…';
export const tenPhep = (t, phep) => PHEP.find((p) => p[0] === phep && p[2].includes(kieuTruong(t)))?.[1] || PHEP.find((p) => p[0] === phep)?.[1] || phep;
export const canGiaTri = (phep) => PHEP.find((p) => p[0] === phep)?.[3] ?? true;
/** Nhánh kiểu cũ {truong, phep, gia_tri} → kiểu mới {ket_hop, dieu_kien: [...]}. */
export const nhanhMoi = (b) => (Array.isArray(b.dieu_kien) ? b
  : { id: b.id, ket_hop: 'va', dieu_kien: [{ truong: b.truong || '', phep: b.phep || '=', gia_tri: b.gia_tri ?? '' }] });
/** Câu mô tả một điều kiện để hiện trên nút: "Giá trị (đ) lớn hơn 50.000.000", "Hạn chót còn ≤ 3 ngày". */
export function moTaDieuKien(d) {
  const k = kieuTruong(d.truong);
  const g = d.gia_tri ?? '';
  if (d.phep === 'con_duoi_ngay') return `${tenTruong(d.truong)} còn ≤ ${g === '' ? '…' : g} ngày`;
  let v = '';
  if (canGiaTri(d.phep)) {
    if (g === '') v = '…';
    else if (k === 'so' && !Number.isNaN(Number(g))) v = Number(g).toLocaleString('vi-VN');
    else if (k === 'ngay' && /^\d{4}-\d{2}-\d{2}$/.test(g)) v = g.split('-').reverse().join('/');
    else if (k === 'uu_tien') v = Object.fromEntries(UU_TIEN_LUONG)[g] || g;
    else v = `"${g}"`;
  }
  return `${tenTruong(d.truong)} ${tenPhep(d.truong, d.phep)}${v ? ` ${v}` : ''}`;
}
export const DON_VI_CHO = [['phut', 'phút'], ['gio', 'giờ'], ['ngay', 'ngày']];

/** Cấu hình mặc định khi thả nút / nối dây. */
export const ma = (tienTo) => `${tienTo}_${Math.random().toString(36).slice(2, 9)}`;
export function cauHinhMoi(loai) {
  if (loai === 're_nhanh') return { nhanh: [{ id: ma('b'), ket_hop: 'va', dieu_kien: [{ truong: 'gia_tri', phep: '>', gia_tri: '' }] }] };
  if (loai === 'cho') return { kieu: 'khoang', so: 1, don_vi: 'ngay', bo_neu_ket_thuc: true };
  if (loai === 'cap_nhat') return { uu_tien: '', han_chot_sau: '', giao_cho: '' };
  if (loai === 'duyet') return { vai_tro: '' };
  if (loai === 'thong_bao') return { gui_cho: 'nguoi_phu_trach', noi_dung: '', kenh_email: false };
  if (loai === 'ghi_chu') return { noi_dung: '', mau: 'vang' };
  return {};
}
export const CANH_MAC_DINH = { giao_cho: 'nguoi_phu_trach_nguon', cong_ty_dich: 'cung_cong_ty', nguon_duoc_xem: 'tom_tat' };
