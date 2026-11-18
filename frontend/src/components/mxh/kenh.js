// Nhãn / biểu tượng theo kênh mạng xã hội (dùng chung trang Mạng xã hội)
import { Facebook, MessageCircle } from 'lucide-react';

export const KENH = {
  facebook: { ten: 'Facebook', Icon: Facebook, donVi: 'Trang', han: '24 giờ', nut: 'Kết nối bằng Facebook' },
  zalo: { ten: 'Zalo', Icon: MessageCircle, donVi: 'OA', han: '7 ngày', nut: 'Kết nối Zalo OA' },
};
export const kenhCua = (k) => KENH[k] || KENH.facebook;
