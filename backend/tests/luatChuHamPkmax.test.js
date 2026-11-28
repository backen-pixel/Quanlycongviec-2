// Luật chủ hàm (PM, 28/11): không file migration 3xx (dải đội AI, 351–399) được `create [or replace] function` một hàm mà bản của pkmax-bit (046–299) đã định nghĩa,
// trừ NGOẠI LỆ có lý do (pkmax-bit phải xác nhận). Lý do: dải 3xx chạy SAU dải ≤299 nên mọi lần pkmax-bit sửa hàm ở 27x… sẽ bị 3xx đè lại khi dựng CSDL mới (lỗi 048 từng xảy ra).
// Phần việc của đội AI phải làm bằng trigger / hàm riêng. Thêm ngoại lệ ở đây KÈM lý do, rồi báo pkmax-bit.
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const DB = path.join(__dirname, '..', '..', 'database');

// File 046–299 do ĐỘI AI viết (PR #23–25) — không thuộc luật này.
const FILE_DOI_AI = [/^048_chuyen_cong_ty_va_khoa_the/, /^049_/, /^050_(bh_|chot_ky|tach_nhiem|tinh_lai)/];

// Ngoại lệ nhóm C: hàm → lý do (đang chờ pkmax-bit xác nhận)
const NGOAI_LE = {
  ds_ban_ghi: '362 / 369: trần 5000 dòng (K11) buộc sửa thân hàm; 369 gộp trên bản 264',
  chuyen_lead_noi_bo: '352 / 356 / 369: 5 tham số p_chuyen_tay (KENH-2), không ghép khách theo SĐT tin nhắn, thông báo chỉ mã (PII-4)',
  luong_den: '356 / 369: bốn câu thông báo chỉ mang mã thẻ (PII-4)',
  tao_the_khach: '356 / 369: thông báo chỉ mã, giữ kiểm SĐT chặn của 072',
  duoc_vao_kenh: '361 / 369: nhánh hop_thu siết theo công ty — không làm được bằng policy (policy permissive chỉ nới)',
  nhac_viec_phat_sinh: '369: chống lặp theo thong_bao.viec_id vì 356 thay nội dung thông báo bằng mã thẻ',
};

const tenHam = (nd) => {
  const ten = new Set();
  const re = /create\s+(?:or\s+replace\s+)?function\s+public\.([a-z0-9_]+)\s*\(/gi;
  let m;
  while ((m = re.exec(nd))) ten.add(m[1].toLowerCase());
  return ten;
};
const soDau = (f) => Number(f.slice(0, 3));
const laSql = (f) => f.endsWith('.sql') && !f.endsWith('_rollback.sql') && /^\d{3}_/.test(f);

test('file 3xx không viết lại hàm của pkmax-bit (046–299), trừ ngoại lệ ghi rõ lý do', () => {
  const files = fs.readdirSync(DB).filter(laSql);
  const chu = new Map(); // tên hàm → file đầu tiên của pkmax-bit
  for (const f of files) {
    const n = soDau(f);
    if (n < 46 || n > 299 || FILE_DOI_AI.some((r) => r.test(f))) continue;
    for (const t of tenHam(fs.readFileSync(path.join(DB, f), 'utf8'))) if (!chu.has(t)) chu.set(t, f);
  }
  const vi_pham = [];
  for (const f of files) {
    const n = soDau(f);
    if (n < 351 || n > 399) continue;
    for (const t of tenHam(fs.readFileSync(path.join(DB, f), 'utf8'))) {
      if (chu.has(t) && !NGOAI_LE[t]) vi_pham.push(`${f} định nghĩa lại ${t}() (chủ: ${chu.get(t)})`);
    }
  }
  assert.deepStrictEqual(vi_pham, [], 'Hàm của pkmax-bit bị file 3xx viết lại — chuyển sang trigger / hàm riêng, hoặc thêm ngoại lệ có lý do:\n' + vi_pham.join('\n'));
});

test('mọi ngoại lệ còn đúng thực tế (hàm vẫn có ở dải ≤299 và vẫn bị 3xx định nghĩa lại), không để ngoại lệ thừa', () => {
  const files = fs.readdirSync(DB).filter(laSql);
  const cu = new Set(); const moi = new Set();
  for (const f of files) {
    const n = soDau(f);
    const ten = tenHam(fs.readFileSync(path.join(DB, f), 'utf8'));
    if (n >= 46 && n <= 299 && !FILE_DOI_AI.some((r) => r.test(f))) ten.forEach((t) => cu.add(t));
    if (n >= 351 && n <= 399) ten.forEach((t) => moi.add(t));
  }
  const thua = Object.keys(NGOAI_LE).filter((t) => !(cu.has(t) && moi.has(t)));
  assert.deepStrictEqual(thua, [], 'Ngoại lệ không còn cần: ' + thua.join(', '));
});
