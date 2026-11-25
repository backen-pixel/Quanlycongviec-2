/** Đọc CSV đơn giản (ngoặc kép, dấu phẩy / chấm phẩy, xuống dòng trong ô) — cùng luật với backend/src/helpers/csv.js. */
export function docCsv(text) {
  const s = String(text).replace(/^﻿/, '');
  const dong = []; let o = ''; let hang = []; let ngoac = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (ngoac) {
      if (c === '"' && s[i + 1] === '"') { o += '"'; i++; } else if (c === '"') ngoac = false; else o += c;
    } else if (c === '"') ngoac = true;
    else if (c === ',' || c === ';') { hang.push(o); o = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && s[i + 1] === '\n') i++;
      hang.push(o); o = '';
      if (hang.some((x) => x.trim() !== '')) dong.push(hang);
      hang = [];
    } else o += c;
  }
  hang.push(o);
  if (hang.some((x) => x.trim() !== '')) dong.push(hang);
  return dong;
}

const bo = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase().replace(/[^a-z]/g, '');
// tiêu đề cột chấp nhận cả có dấu / không dấu
const COT = { hovaten: 'ho_ten', hoten: 'ho_ten', email: 'email', sodienthoai: 'so_dien_thoai', sdt: 'so_dien_thoai', ngayvao: 'ngay_vao',
  phongban: 'phong_ban', khuvuc: 'khu_vuc', chucdanh: 'chuc_danh' };

/** Bảng CSV → mảng object theo khoá API; ngày dd/mm/yyyy đổi sang yyyy-mm-dd. */
export function csvThanhNhanVien(text) {
  const [dau, ...than] = docCsv(text);
  if (!dau) return [];
  const khoa = dau.map((t) => COT[bo(t)] || null);
  return than.map((h) => {
    const o = {};
    khoa.forEach((k, i) => { if (k) o[k] = (h[i] || '').trim(); });
    const m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(o.ngay_vao || '');
    if (m) o.ngay_vao = `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}`;
    return o;
  });
}

/** Tải bảng (mảng các hàng, hàng đầu là tiêu đề) thành CSV: BOM UTF-8 để Excel đọc đúng dấu, dấu phẩy, bọc "" khi cần. */
export function taiCsv(tenFile, dong) {
  const o = (v) => { const s = v == null ? '' : String(v); return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; };
  const url = URL.createObjectURL(new Blob([`﻿${dong.map((r) => r.map(o).join(',')).join('\r\n')}`], { type: 'text/csv;charset=utf-8' }));
  Object.assign(document.createElement('a'), { href: url, download: tenFile }).click();
  URL.revokeObjectURL(url);
}

export const MAU_CSV = '﻿Họ và tên,Email,Số điện thoại,Ngày vào,Phòng ban,Khu vực,Chức danh\r\nNguyễn Văn An,an.nguyen@congty.vn,0901234567,01/12/2026,Kinh doanh,Hà Nội,Nhân viên kinh doanh\r\n';
