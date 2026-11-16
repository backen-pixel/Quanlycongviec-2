import { Bell, Boxes, Factory, GitBranch, Handshake, ShieldCheck, StickyNote, Truck } from 'lucide-react';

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

export const ICON_MODULE = { crm: Handshake, san_xuat: Factory, ldvc: Truck };
export const iconModule = (m) => ICON_MODULE[m?.ma] || Boxes;

/** Nút logic (không phải module). */
export const NUT_LOGIC = {
  re_nhanh: { ten: 'Rẽ nhánh', moTa: 'Chọn đường theo điều kiện', icon: GitBranch, mau: 'bg-amber-500', vien: 'border-amber-400' },
  duyet: { ten: 'Duyệt', moTa: 'Chờ người có vai trò bấm duyệt', icon: ShieldCheck, mau: 'bg-violet-600', vien: 'border-violet-400' },
  thong_bao: { ten: 'Thông báo', moTa: 'Báo cho người / vai trò', icon: Bell, mau: 'bg-sky-500', vien: 'border-sky-400' },
  ghi_chu: { ten: 'Ghi chú', moTa: 'Giấy note chú thích, không chạy', icon: StickyNote, mau: 'bg-yellow-400', vien: 'border-yellow-400' },
};

export const GIAY_NOTE = {
  vang: 'bg-yellow-100 border-yellow-300', hong: 'bg-pink-100 border-pink-300',
  xanh: 'bg-sky-100 border-sky-300', luc: 'bg-emerald-100 border-emerald-300',
};

export const LOAI_BUOC = { bat_dau: 'Bắt đầu', thuong: 'Giai đoạn', thang: 'Hoàn thành', huy: 'Huỷ / thua' };
export const CHAM_BUOC = { bat_dau: 'bg-blue-500', thuong: 'bg-slate-400', thang: 'bg-emerald-500', huy: 'bg-rose-400' };

export const PHEP = [['=', 'bằng'], ['!=', 'khác'], ['>', 'lớn hơn'], ['<', 'nhỏ hơn'], ['chua', 'có chứa']];

/** Cấu hình mặc định khi thả nút / nối dây. */
export const ma = (tienTo) => `${tienTo}_${Math.random().toString(36).slice(2, 9)}`;
export function cauHinhMoi(loai) {
  if (loai === 're_nhanh') return { nhanh: [{ id: ma('b'), truong: '', phep: '=', gia_tri: '' }] };
  if (loai === 'duyet') return { vai_tro: '' };
  if (loai === 'thong_bao') return { gui_cho: 'nguoi_phu_trach', noi_dung: '' };
  if (loai === 'ghi_chu') return { noi_dung: '', mau: 'vang' };
  return {};
}
export const CANH_MAC_DINH = { giao_cho: 'nguoi_phu_trach_nguon', cong_ty_dich: 'cung_cong_ty', nguon_duoc_xem: 'tom_tat' };
