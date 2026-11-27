/** Lệnh bình luận "/task" (như QLCV1 commentPhatSinhTask.js) — hai dạng, hạn BẮT BUỘC ở cả hai:
 *    /task <Loại phát sinh>: nội dung | hạn 12/11 15:30 @Tên   → người nhận theo loại (Cài đặt → Phát sinh) + @tên ghi sau hạn
 *    /task : nội dung | 12/11 | Nhựt, @Trương               → tự ghi nội dung, thời gian, người
 *  Ngày: 12/11, 12/11/2026, 12/11 15:30, hôm nay, mai. Ngày đã qua trong năm (gõ 05/01 vào tháng 12) hiểu là năm sau. */

const LENH = /^\/\s*task(?![^\s:])\s*([\s\S]*)$/i;
const NGAY = '(?:(hom nay|hôm nay|nay|mai|ngay mai|ngày mai)|(\\d{1,2})[/-](\\d{1,2})(?:[/-](\\d{2,4}))?)(?:\\s+(\\d{1,2})[:h](\\d{2}))?';
const O_NGAY = new RegExp(`^(?:h[aạ]n\\s+)?${NGAY}$`, 'i');
const DUOI_HAN = new RegExp(`\\s*[|·-]?\\s*h[aạ]n\\s+${NGAY}((?:\\s*@[^|@]+)*)\\s*$`, 'i');

export const boDau = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase().replace(/\s+/g, ' ').trim();
const hai = (n) => String(n).padStart(2, '0');

/** Nhóm khớp ngày → { ngay: 'YYYY-MM-DD', gio: 'HH:MM' | null, chu: 'dd/mm[ hh:mm]' } hoặc null khi ngày sai. */
function hanTu(m, homNay) {
  let y = homNay.getFullYear(); let mo; let d;
  if (m[1]) {
    const x = new Date(homNay); x.setDate(x.getDate() + (/mai/.test(boDau(m[1])) ? 1 : 0));
    y = x.getFullYear(); mo = x.getMonth() + 1; d = x.getDate();
  } else {
    d = Number(m[2]); mo = Number(m[3]);
    if (m[4]) y = Number(m[4]) < 100 ? 2000 + Number(m[4]) : Number(m[4]);
    else if (mo < homNay.getMonth() + 1 || (mo === homNay.getMonth() + 1 && d < homNay.getDate())) y += 1;
  }
  const kt = new Date(y, mo - 1, d);
  if (kt.getMonth() !== mo - 1 || kt.getDate() !== d) return null;   // 31/02, 13/13…
  const gio = m[5] != null ? `${hai(Math.min(23, Number(m[5])))}:${hai(Math.min(59, Number(m[6])))}` : null;
  return { ngay: `${y}-${hai(mo)}-${hai(d)}`, gio, chu: `${hai(d)}/${hai(mo)}${gio ? ` ${gio}` : ''}` };
}

/** Tách "| hạn …" (kèm "@tên" viết sau hạn) ở cuối câu. */
function tachDuoiHan(chu, homNay) {
  const m = chu.match(DUOI_HAN);
  const han = m && hanTu(m, homNay);
  if (!han) return { chu: chu.trim(), han: null, nguoi: [] };
  const nguoi = String(m[7] || '').split('@').map((x) => x.trim()).filter(Boolean);
  return { chu: chu.slice(0, m.index).trim(), han, nguoi };
}

/** Đọc cả dòng bình luận. null = không phải lệnh /task.
 *  { kieu: 'loai' | 'tu_do', loai, tenLoai, tieuDe, han, nguoi: [tên], chuThoiGian, saiThoiGian } */
export function docLenhTask(text, dsLoai = [], homNay = new Date()) {
  const m = String(text || '').trim().match(LENH);
  if (!m) return null;
  const sau = m[1].trim();
  const hai_cham = sau.indexOf(':');
  if (hai_cham < 0) { const x = tachDuoiHan(sau, homNay); return { kieu: 'loai', loai: null, tenLoai: '', tieuDe: x.chu, han: x.han, nguoi: x.nguoi }; }
  const tenLoai = sau.slice(0, hai_cham).trim();
  const than = sau.slice(hai_cham + 1);
  if (!tenLoai) {
    const o = than.split('|').map((x) => x.trim());
    const chuThoiGian = o[1] || '';
    const mt = chuThoiGian && chuThoiGian.match(O_NGAY);
    const han = mt ? hanTu(mt, homNay) : null;
    const nguoi = (o[2] || '').replace(/\s+@/g, ', @').split(/[,;]/).map((x) => x.trim().replace(/^@+/, '').trim()).filter(Boolean);
    return { kieu: 'tu_do', loai: null, tenLoai: '', tieuDe: o[0] || '', han, nguoi, chuThoiGian, saiThoiGian: !!chuThoiGian && !han };
  }
  const x = tachDuoiHan(than, homNay);
  const can = boDau(tenLoai);
  const loai = dsLoai.find((l) => boDau(l.ten) === can) || (can.length >= 3 && dsLoai.find((l) => boDau(l.ten).startsWith(can))) || null;
  return { kieu: 'loai', loai, tenLoai, tieuDe: x.chu, han: x.han, nguoi: x.nguoi };
}

/** Khớp tên gõ tay với danh sách người { id, ho_ten } — không dấu, khớp cả một phần tên. */
export function khopNguoi(ten, ds) {
  const khop = []; const thieu = []; const trung = []; const da = new Set();
  for (const t of ten) {
    const can = boDau(t);
    if (!can) continue;
    const dung = ds.filter((n) => boDau(n.ho_ten) === can);
    const gan = dung.length ? dung : ds.filter((n) => boDau(n.ho_ten).includes(can) || boDau(n.ho_ten).split(' ').includes(can));
    const moi = [...new Map(gan.map((n) => [n.id, n])).values()];
    if (!moi.length) thieu.push(t); else if (moi.length > 1) trung.push(t); else if (!da.has(moi[0].id)) { da.add(moi[0].id); khop.push(moi[0]); }
  }
  return { khop, thieu, trung };
}

/** Đặt / bỏ hạn trong dòng lệnh (ô chọn ngày): dạng tự do ghi vào ô giữa, dạng có loại ghi đuôi "| hạn …" (giữ "@tên" sau hạn). */
export function datHanVaoLenh(text, ngay, gio = '') {
  const md = String(ngay || '').match(/^(\d{4})-(\d{2})-(\d{2})$/);
  const chuHan = md ? `${md[3]}/${md[2]}${gio ? ` ${gio}` : ''}` : '';
  const m = String(text || '').match(LENH);
  if (!m) return text;
  const dau = text.slice(0, text.length - m[1].length);
  const sau = m[1];
  const hc = sau.indexOf(':');
  if (hc >= 0 && !sau.slice(0, hc).trim()) {   // tự do
    const o = sau.slice(hc + 1).split('|').map((x) => x.trim());
    while (o.length < 3) o.push('');
    o[1] = chuHan;
    while (o.length > 1 && !o[o.length - 1]) o.pop();
    return `${dau}${sau.slice(0, hc + 1)} ${o.join(' | ')}`;
  }
  const x = tachDuoiHan(sau, new Date());
  const nguoi = x.nguoi.length ? ` ${x.nguoi.map((n) => `@${n}`).join(' ')}` : '';
  return `${dau}${x.chu}${chuHan ? ` | hạn ${chuHan}` : ''}${nguoi}`;
}
