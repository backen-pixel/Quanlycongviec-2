/** CSV cho Excel tiếng Việt: BOM UTF-8, dấu phẩy, bọc "" khi cần, chặn công thức (CSV injection). */
function o(v) {
  if (v == null) return '';
  let s = String(v);
  // ngày ISO → dd/mm/yyyy (quy ước hiển thị chung; nhập CSV đã đọc được dạng này)
  const n = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (n) s = `${n[3]}/${n[2]}/${n[1]}`;
  // ô bắt đầu bằng = + - @ sẽ bị Excel chạy như công thức → thêm ' phía trước
  if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
  return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
}

/** cot: [[khoá, tiêu đề]], dong: object[] */
function taoCsv(cot, dong) {
  const dau = cot.map(([, t]) => o(t)).join(',');
  const than = dong.map((r) => cot.map(([k]) => o(r[k])).join(','));
  return `﻿${[dau, ...than].join('\r\n')}\r\n`;
}

/** Đọc CSV đơn giản (có ngoặc kép, dấu phẩy, xuống dòng trong ô). Trả mảng mảng chuỗi. */
function docCsv(text) {
  const s = String(text).replace(/^﻿/, '');
  const dong = []; let o2 = ''; let hang = []; let trongNgoac = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (trongNgoac) {
      if (c === '"' && s[i + 1] === '"') { o2 += '"'; i++; } else if (c === '"') trongNgoac = false; else o2 += c;
    } else if (c === '"') trongNgoac = true;
    else if (c === ',' || c === ';') { hang.push(o2); o2 = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && s[i + 1] === '\n') i++;
      hang.push(o2); o2 = '';
      if (hang.some((x) => x.trim() !== '')) dong.push(hang);
      hang = [];
    } else o2 += c;
  }
  hang.push(o2);
  if (hang.some((x) => x.trim() !== '')) dong.push(hang);
  return dong;
}

module.exports = { taoCsv, docCsv };
