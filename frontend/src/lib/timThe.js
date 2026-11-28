// Ô tìm trên trang module (Kanban / Danh sách): một thẻ khớp khi MỌI từ gõ đều khớp một trường nào đó — không dấu, không phân biệt hoa thường.
// Trường: tiêu đề lead / deal, tên khách, SĐT (tiêu đề + SĐT khách; 84xxx = 0xxx, bỏ dấu cách / chấm), #số thẻ, người phụ trách,
// địa chỉ, nguồn, trang Facebook / Zalo, nhãn, giai đoạn. Gõ cả cụm SĐT có dấu cách ("0902 661 762") vẫn coi là một SĐT.
import { boDau } from './lenhTask.js';

const soCua = (t) => String(t || '').replace(/\D/g, '');
const chuanSdt = (s) => s.replace(/^84(?=\d{9})/, '0');

/** Chuẩn bị câu tìm một lần: [] = không lọc. */
export function tachTim(tim) {
  const q = String(tim || '').trim();
  if (!q) return [];
  if (/^\+?[\d .-]{6,}$/.test(q)) return [{ so: chuanSdt(soCua(q)) }];   // cả câu là một SĐT
  return boDau(q).split(' ').filter((w) => w && w !== '#').map((w) => (/^#\d+$/.test(w) ? { ma: w.slice(1) }   // "#183" = đúng mã thẻ
    : /^\d+$/.test(w) ? { chu: w, so: chuanSdt(w) } : { chu: w.replace(/^#/, '') }));
}

/** b = dòng ds_ban_ghi; tenBuoc = tên giai đoạn của thẻ (không bắt buộc). */
export function khopTim(b, tu, tenBuoc = '') {
  if (!tu.length) return true;
  const chu = boDau([b.tieu_de, b.khach_ten, b.phu_trach, b.dia_chi, b.nguon, ...(b.trang || []), ...(b.nhan || []).map((n) => n.ten), tenBuoc].join(' | '));
  const sdt = [soCua(b.tieu_de), chuanSdt(soCua(b.khach_sdt))].join('|');
  return tu.every((w) => (w.ma != null ? String(b.so) === w.ma : false) || (w.chu != null && chu.includes(w.chu))
    || (w.so != null && (String(b.so) === w.so || (w.so.length >= 3 && sdt.includes(w.so)))));
}
