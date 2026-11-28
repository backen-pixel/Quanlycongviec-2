// Luật chủ hàm (PM, 28/11): không file migration ≥300 (dải đội AI) được `create [or replace] function` một hàm mà bản của pkmax-bit (046–299) đã định nghĩa,
// trừ NGOẠI LỆ ghi theo cặp (file, hàm) kèm lý do — pkmax-bit phải xác nhận. Lý do: dải 3xx chạy SAU dải ≤299 nên mọi lần pkmax-bit sửa hàm ở 27x… sẽ bị 3xx đè lại khi dựng
// CSDL mới (lỗi 048 từng xảy ra). Phần việc của đội AI làm bằng trigger / hàm riêng.
// Dải 001–045: CHẾ ĐỘ BÁO CÁO (in danh sách, không làm đỏ) — hàm đó do bản 3xx của đội AI làm chủ từ nay (PM chốt).
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const DB = path.join(__dirname, '..', '..', 'database');

// File 046–299 do ĐỘI AI viết (PR #23–25) — không thuộc luật này.
const FILE_DOI_AI = [/^048_chuyen_cong_ty_va_khoa_the/, /^049_/, /^050_(bh_|chot_ky|tach_nhiem|tinh_lai)/];

// Ngoại lệ nhóm C theo cặp 'file:hàm' (file không kèm .sql) → lý do
const NGOAI_LE = {
  '362_danh_sach_co_tran:ds_ban_ghi': 'trần 5000 dòng (K11) buộc sửa thân hàm',
  '369_noi_pr22_nam_ham:ds_ban_ghi': 'gộp trên bản 264 + trần limit 5001 (K11); bỏ bản 2 tham số của 362',
  '352_kenh_lead_va_the_ket_thuc:chuyen_lead_noi_bo': '5 tham số p_chuyen_tay (KENH-2), không ghép khách theo SĐT tin nhắn',
  '356_du_lieu_khach_nhat_ky_thong_bao:chuyen_lead_noi_bo': 'thông báo chỉ mã (PII-4)',
  '369_noi_pr22_nam_ham:chuyen_lead_noi_bo': 'gộp 110 + 352/356 (5 tham số, thông báo chỉ mã)',
  '356_du_lieu_khach_nhat_ky_thong_bao:luong_den': 'bốn câu thông báo chỉ mã thẻ (PII-4)',
  '369_noi_pr22_nam_ham:luong_den': 'gộp 110 + 356',
  '356_du_lieu_khach_nhat_ky_thong_bao:tao_the_khach': 'thông báo chỉ mã, giữ kiểm SĐT chặn 072',
  '369_noi_pr22_nam_ham:tao_the_khach': 'gộp 110 + 072 + 356',
  '369_noi_pr22_nam_ham:gop_doi_tac': 'N1: 359 làm tu_dong_nhat_ky bất biến; gộp khách bật cờ app.cho_sua_nhat_ky chỉ quanh câu UPDATE cột trỏ (không nới trigger 359)',
  '369_noi_pr22_nam_ham:nhac_viec_phat_sinh': 'chống lặp theo thong_bao.viec_id vì 356 thay nội dung thông báo bằng mã thẻ',
};

// Bộ quét SQL biết chuỗi '…' (có '' thoát), chuỗi dollar $$…$$ / $tag$…$tag$, chú thích dòng và chú thích khối LỒNG NHAU, định danh "…".
// Trả về mã SQL với chú thích → khoảng trắng, nội dung chuỗi / dollar → rỗng (giữ dấu phân cách). KHÔNG dùng regex xoá chú thích.
function lamSachSql(src) {
  let out = ''; let i = 0; const n = src.length;
  while (i < n) {
    const c = src[i]; const c2 = src[i + 1];
    if (c === '-' && c2 === '-') { while (i < n && src[i] !== '\n') i++; out += ' '; continue; }
    if (c === '/' && c2 === '*') {
      let d = 1; i += 2;
      while (i < n && d > 0) {
        if (src[i] === '/' && src[i + 1] === '*') { d++; i += 2; } else if (src[i] === '*' && src[i + 1] === '/') { d--; i += 2; } else i++;
      }
      out += ' '; continue;
    }
    if (c === "'") {
      i++;
      while (i < n) { if (src[i] === "'") { if (src[i + 1] === "'") i += 2; else { i++; break; } } else i++; }
      out += "''"; continue;
    }
    if (c === '"') { let k = i + 1; while (k < n && src[k] !== '"') k++; out += src.slice(i, k + 1); i = k + 1; continue; }
    if (c === '$') {
      const m = /^\$([A-Za-z_][A-Za-z0-9_]*)?\$/.exec(src.slice(i, i + 80));
      if (m) {
        const tag = m[0]; const k = src.indexOf(tag, i + tag.length);
        out += tag + tag;
        i = k < 0 ? n : k + tag.length;
        continue;
      }
    }
    out += c; i++;
  }
  return out;
}

/** Tên hàm: bỏ chú thích, ngoặc kép, schema (public.), chữ hoa → chữ thường. */
function tenHam(nd0) {
  const nd = lamSachSql(nd0);
  const ten = new Set();
  const re = /create\s+(?:or\s+replace\s+)?function\s+(?:"?public"?\s*\.\s*)?"?([A-Za-z0-9_]+)"?\s*\(/gi;
  let m;
  while ((m = re.exec(nd))) ten.add(m[1].toLowerCase());
  return ten;
}
const soDau = (f) => Number(f.slice(0, 3));
const laSql = (f) => f.endsWith('.sql') && !f.endsWith('_rollback.sql') && /^\d{3}_/.test(f);
const khoaFile = (f) => f.replace(/\.sql$/, '');

/** files: { tênFile: nộiDung }. Trả về { viPham, baoCao, chu } theo luật. */
function quet(files) {
  const ds = Object.keys(files).filter(laSql).sort();
  const chu = new Map();      // hàm ≤299 của pkmax-bit → file đầu tiên
  const cu = new Map();       // hàm 001–045
  for (const f of ds) {
    const n = soDau(f);
    const ten = tenHam(files[f]);
    if (n >= 46 && n <= 299 && !FILE_DOI_AI.some((r) => r.test(f))) ten.forEach((t) => { if (!chu.has(t)) chu.set(t, f); });
    else if (n <= 45) ten.forEach((t) => { if (!cu.has(t)) cu.set(t, f); });
  }
  const viPham = []; const baoCao = [];
  for (const f of ds) {
    if (soDau(f) < 300) continue;
    for (const t of tenHam(files[f])) {
      if (chu.has(t) && !NGOAI_LE[khoaFile(f) + ':' + t]) viPham.push(`${f} định nghĩa lại ${t}() (chủ: ${chu.get(t)})`);
      else if (!chu.has(t) && cu.has(t)) baoCao.push(`${f}: ${t}() (bản 001–045: ${cu.get(t)})`);
    }
  }
  return { viPham, baoCao, chu };
}
const docDb = () => Object.fromEntries(fs.readdirSync(DB).filter(laSql).map((f) => [f, fs.readFileSync(path.join(DB, f), 'utf8')]));

test('file ≥300 không viết lại hàm của pkmax-bit (046–299), trừ ngoại lệ (file, hàm) ghi rõ lý do', () => {
  const { viPham } = quet(docDb());
  assert.deepStrictEqual(viPham, [], 'Hàm của pkmax-bit bị file ≥300 viết lại — chuyển sang trigger / hàm riêng, hoặc thêm ngoại lệ (file:hàm) có lý do:\n' + viPham.join('\n'));
});

test('mọi ngoại lệ còn đúng thực tế (cặp file:hàm có thật và hàm vẫn thuộc dải ≤299)', () => {
  const files = docDb();
  const { chu } = quet(files);
  const thua = Object.keys(NGOAI_LE).filter((k) => {
    const [f, h] = k.split(':');
    const co = Object.keys(files).find((x) => khoaFile(x) === f);
    return !co || !tenHam(files[co]).has(h) || !chu.has(h);
  });
  assert.deepStrictEqual(thua, [], 'Ngoại lệ không còn cần / sai tên: ' + thua.join(', '));
});

test('dải 001–045 (chế độ BÁO CÁO): in hàm cũ bị file ≥300 viết lại, không làm đỏ', (t) => {
  const { baoCao } = quet(docDb());
  t.diagnostic(`hàm 001–045 bị file ≥300 viết lại: ${baoCao.length}`);
  if (process.env.IN_BAO_CAO) console.log(baoCao.join('\n'));
  assert.ok(Array.isArray(baoCao));
});

// ── Tự kiểm bộ quét: các ca giả lập Codex nêu PHẢI bị bắt ──
test('bộ quét bắt tên hàm trong ngoặc kép / không schema / chú thích chen giữa / dải từ 400 / file 350', () => {
  const sql = (ten, so) => `create or replace function ${ten}(a int) returns int as $$ select ${so} $$ language sql;`;
  const goc = { '150_pkmax.sql': sql('public.duyet_luong', 1) };
  const ca = [
    ['ngoặc kép + schema + chữ hoa', { ...goc, '360_ai.sql': sql('"public"."Duyet_Luong"', 2) }],
    ['không có schema', { ...goc, '360_ai.sql': sql('duyet_luong', 2) }],
    ['file 350', { ...goc, '350_ai.sql': sql('public.duyet_luong ', 2).toUpperCase() }],
    ['dải từ 400', { ...goc, '412_ai.sql': sql('public.duyet_luong', 2) }],
    ['chú thích chen giữa schema và tên', { ...goc, '361_ai.sql': sql('public./*x*/duyet_luong', 2) }],
    ['định nghĩa giữa `-- /*` và `-- */`', { ...goc, '361_ai.sql': '-- /*\n' + sql('public.duyet_luong', 2) + '\n-- */' }],
    ['select \'--\'; create … cùng dòng', { ...goc, '361_ai.sql': "select '--'; " + sql('public.duyet_luong', 2) }],
    ['sau chú thích khối lồng nhau đã đóng', { ...goc, '361_ai.sql': '/* a /* b */ c */ ' + sql('public.duyet_luong', 2) }],
    ['chú thích dòng chen giữa', { ...goc, '361_ai.sql': 'create or replace function public. -- x\n duyet_luong(a int) returns int as $$ select 2 $$ language sql;' }],
  ];
  for (const [ten, files] of ca) assert.strictEqual(quet(files).viPham.length, 1, `ca "${ten}" phải bị bắt`);
  // chú thích khối lồng nhau che định nghĩa: KHÔNG báo nhầm
  assert.strictEqual(quet({ ...goc, '361_ai.sql': '/* a /* b */ ' + sql('public.duyet_luong', 2) + ' */' }).viPham.length, 0, 'định nghĩa nằm trong chú thích khối lồng nhau không bị tính');
  // hàm chỉ có trong dollar-quote / chuỗi không phải định nghĩa
  assert.strictEqual(quet({ ...goc, '361_ai.sql': "select $$ " + sql('public.duyet_luong', 2) + " $$; select 'x ' || ' create function public.duyet_luong(a int)';" }).viPham.length, 0, 'tên hàm trong chuỗi / dollar-quote không bị tính');
  // hàm chỉ nằm trong chú thích KHÔNG bị tính
  assert.strictEqual(quet({ ...goc, '361_ai.sql': '-- create or replace function public.duyet_luong(a int)\n/* create function duyet_luong(a int) */ select 1;' }).viPham.length, 0, 'tên hàm trong chú thích không phải định nghĩa');
  // ngoại lệ chỉ áp theo ĐÚNG cặp (file, hàm): cùng hàm ở file khác vẫn bị bắt
  const khac = { '150_pkmax.sql': sql('public.ds_ban_ghi', 1), '399_khac.sql': sql('public.ds_ban_ghi', 2) };
  assert.strictEqual(quet(khac).viPham.length, 1, 'ngoại lệ theo cặp: ds_ban_ghi ở file không nằm trong danh sách phải bị bắt');
  // hàm 001–045 chỉ báo cáo
  const cu = { '020_cu.sql': sql('public.ham_cu', 1), '360_ai.sql': sql('public.ham_cu', 2) };
  const r = quet(cu);
  assert.strictEqual(r.viPham.length, 0, 'hàm 001–045 không làm đỏ');
  assert.strictEqual(r.baoCao.length, 1, 'hàm 001–045 được báo cáo');
});
