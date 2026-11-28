// Màu giai đoạn pipeline (259, khớp check của module_buoc.mau). Dùng mã màu (style) thay lớp Tailwind để không phải liệt kê lớp động.
export const MAU_GD = [
  ['xam', 'Xám', '#94a3b8'], ['lam', 'Xanh dương', '#2563eb'], ['cham', 'Chàm', '#4f46e5'], ['tim', 'Tím', '#9333ea'], ['hong', 'Hồng', '#db2777'],
  ['do', 'Đỏ', '#dc2626'], ['cam', 'Cam', '#ea580c'], ['vang', 'Vàng', '#ca8a04'], ['xanh', 'Xanh ngọc', '#0d9488'], ['luc', 'Xanh lá', '#16a34a'],
];
const HEX = Object.fromEntries(MAU_GD.map(([k, , h]) => [k, h]));
/** Mã màu của giai đoạn đã đặt màu; null = chưa đặt (giao diện tự theo loại giai đoạn như cũ). */
export const mauGd = (g) => HEX[g?.mau] || null;
