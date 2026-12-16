// Luật chủ hàm (PM, 28/11): không file migration 300–399 (dải đội AI) được `create [or replace] function` một hàm mà bản của pkmax-bit (046–299) đã định nghĩa,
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
  '590_danh_sach_co_tran:ds_ban_ghi': 'trần 5000 dòng (K11) buộc sửa thân hàm',
  '597_noi_pr22_nam_ham:ds_ban_ghi': 'gộp trên bản 264 + trần limit 5001 (K11); bỏ bản 2 tham số của 590',
  '580_kenh_lead_va_the_ket_thuc:chuyen_lead_noi_bo': '5 tham số p_chuyen_tay (KENH-2), không ghép khách theo SĐT tin nhắn',
  '584_du_lieu_khach_nhat_ky_thong_bao:chuyen_lead_noi_bo': 'thông báo chỉ mã (PII-4)',
  '597_noi_pr22_nam_ham:chuyen_lead_noi_bo': 'gộp 110 + 580/584 (5 tham số, thông báo chỉ mã)',
  '584_du_lieu_khach_nhat_ky_thong_bao:luong_den': 'bốn câu thông báo chỉ mã thẻ (PII-4)',
  '597_noi_pr22_nam_ham:luong_den': 'gộp 110 + 584',
  '584_du_lieu_khach_nhat_ky_thong_bao:tao_the_khach': 'thông báo chỉ mã, giữ kiểm SĐT chặn 072',
  '597_noi_pr22_nam_ham:tao_the_khach': 'gộp 110 + 072 + 584',
  '597_noi_pr22_nam_ham:gop_doi_tac': 'N1: 587 làm tu_dong_nhat_ky bất biến; gộp khách bật cờ app.cho_sua_nhat_ky chỉ quanh câu UPDATE cột trỏ (không nới trigger 587)',
  '597_noi_pr22_nam_ham:nhac_viec_phat_sinh': 'chống lặp theo thong_bao.viec_id vì 584 thay nội dung thông báo bằng mã thẻ',
};

// Ngoại lệ TẠM (file:hàm → lý do): chỉ được chấp nhận khi
//  (a) cây KHÔNG có định nghĩa của pkmax-bit (046–299 hoặc 400+) cho hàm đó — nhánh riêng chưa có PR #29; hoặc
//  (b) bản CUỐI CÙNG theo thứ tự tên file là của pkmax-bit ở 400+ (bản 3xx bị đè, không còn hiệu lực).
// Ngoài hai trường hợp đó (vd cây có 282 làm chủ mà không có 4xx đè) vẫn báo vi phạm. Xoá khi pkmax-bit làm xong việc nêu ở lý do.
const NGOAI_LE_TAM = {
  '580_kenh_lead_va_the_ket_thuc:dat_nguoi_ban_ghi': 'giữ khoá thẻ kết thúc (B7-R, kiem_the_mo) trên nhánh chưa có PR #29; khi #29 vào, bản 545 thắng — chờ pkmax-bit N2 (thêm kiem_the_mo vào 545) rồi XOÁ ngoại lệ và đoạn trong 580',
  '584_du_lieu_khach_nhat_ky_thong_bao:gui_thong_bao': 'nhánh chưa có PR #29: realtime chỉ phát nội dung đã che, không phát khi trigger bỏ dòng; khi #29 vào, 529 thắng — chờ pkmax-bit thêm kiểm id null rồi XOÁ ngoại lệ và hàm trong 584',
};

// HAI bộ quét, vi phạm = HỢP kết quả của cả hai (bộ nào thấy cũng đỏ; chấp nhận báo dư hơn bỏ sót):
//  1. bộ regex cũ: xoá chú thích bằng regex rồi so khớp tên hàm — thô nhưng không bị lừa bởi lỗi lexer.
//  2. bộ quét mới (lexer): biết chuỗi '…' (có '' thoát) và E'…\'…' (thoát bằng \), chuỗi dollar $$…$$ / $tag$…$tag$ (tag Unicode, dài tuỳ ý, KHÔNG mở khi $ dính liền
//     ký tự định danh phía trước như x$$ / foo$tag$), chú thích dòng và chú thích khối LỒNG NHAU, định danh "…". Nội dung dollar-quote được quét ĐỆ QUY (định nghĩa
//     trong DO $$ … CREATE FUNCTION … $$ vẫn bị bắt); chuỗi thường → rỗng.
const LA_DINH_DANH = /[\p{L}\p{N}_$]/u;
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
      const kieuE = i > 0 && /[eE]/.test(src[i - 1]) && (i < 2 || !LA_DINH_DANH.test(src[i - 2]));
      i++;
      while (i < n) {
        if (kieuE && src[i] === '\\') { i += 2; continue; }
        if (src[i] === "'") { if (src[i + 1] === "'") i += 2; else { i++; break; } } else i++;
      }
      out += "''"; continue;
    }
    if (c === '"') { let k = i + 1; while (k < n && src[k] !== '"') k++; out += src.slice(i, k + 1); i = k + 1; continue; }
    if (c === '$' && (i === 0 || !LA_DINH_DANH.test(src[i - 1]))) {
      const m = /^\$([\p{L}_][\p{L}\p{N}_]*)?\$/u.exec(src.slice(i, i + 4000));
      if (m) {
        const tag = m[0]; const k = src.indexOf(tag, i + tag.length);
        const than = k < 0 ? src.slice(i + tag.length) : src.slice(i + tag.length, k);
        out += tag + ' ' + lamSachSql(than) + ' ' + tag;
        i = k < 0 ? n : k + tag.length;
        continue;
      }
    }
    out += c; i++;
  }
  return out;
}

const RE_HAM = /create\s+(?:or\s+replace\s+)?function\s+(?:"?public"?\s*\.\s*)?"?([A-Za-z0-9_]+)"?\s*\(/gi;
const gomTen = (nd, ten) => { let m; const re = new RegExp(RE_HAM.source, 'gi'); while ((m = re.exec(nd))) ten.add(m[1].toLowerCase()); return ten; };
/** Bộ quét cũ (regex xoá chú thích). */
const tenHamCu = (nd) => gomTen(nd.replace(/\/\*[\s\S]*?\*\//g, ' ').replace(/--[^\n]*/g, ' '), new Set());
/** Bộ quét mới (lexer). */
const tenHamMoi = (nd) => gomTen(lamSachSql(nd), new Set());
/** Tên hàm = HỢP hai bộ quét (chuẩn hoá: bỏ ngoặc kép, schema public., chữ thường). */
function tenHam(nd) {
  const ten = tenHamCu(nd);
  tenHamMoi(nd).forEach((t) => ten.add(t));
  return ten;
}
const soDau = (f) => Number(f.slice(0, 3));
const laSql = (f) => f.endsWith('.sql') && !f.endsWith('_rollback.sql') && /^\d{3}_/.test(f);
const khoaFile = (f) => f.replace(/\.sql$/, '');

/** files: { tênFile: nộiDung }. Trả về { viPham, baoCao, chu } theo luật. */
function quet(files) {
  const ds = Object.keys(files).filter(laSql).sort();
  const chu = new Map();      // hàm của pkmax-bit (046–299 và 400+) → file đầu tiên
  const cu = new Map();       // hàm 001–045
  for (const f of ds) {
    const n = soDau(f);
    const ten = tenHam(files[f]);
    if (((n >= 46 && n <= 299) || n >= 400) && !FILE_DOI_AI.some((r) => r.test(f))) ten.forEach((t) => { if (!chu.has(t)) chu.set(t, f); });
    else if (n <= 45) ten.forEach((t) => { if (!cu.has(t)) cu.set(t, f); });
  }
  const cuoi = new Map();     // hàm → file CUỐI CÙNG (theo tên) định nghĩa nó
  for (const f of ds) tenHam(files[f]).forEach((t) => cuoi.set(t, f));
  const viPham = []; const baoCao = [];
  for (const f of ds) {
    if (soDau(f) < 300 || soDau(f) > 399) continue;   // chỉ file đội AI (300–399) bị luật; 400+ là của pkmax-bit
    for (const t of tenHam(files[f])) {
      const k = khoaFile(f) + ':' + t;
      const tamOk = NGOAI_LE_TAM[k] && (!chu.has(t) || (soDau(cuoi.get(t)) >= 400 && !FILE_DOI_AI.some((r) => r.test(cuoi.get(t)))));
      if (chu.has(t) && !NGOAI_LE[k] && !tamOk) viPham.push(`${f} định nghĩa lại ${t}() (chủ: ${chu.get(t)})`);
      else if (!chu.has(t) && cu.has(t)) baoCao.push(`${f}: ${t}() (bản 001–045: ${cu.get(t)})`);
    }
  }
  return { viPham, baoCao, chu, cu };
}
const docDb = () => Object.fromEntries(fs.readdirSync(DB).filter(laSql).map((f) => [f, fs.readFileSync(path.join(DB, f), 'utf8')]));

test('file ≥300 không viết lại hàm của pkmax-bit (046–299), trừ ngoại lệ (file, hàm) ghi rõ lý do', () => {
  const { viPham } = quet(docDb());
  assert.deepStrictEqual(viPham, [], 'Hàm của pkmax-bit bị file ≥300 viết lại — chuyển sang trigger / hàm riêng, hoặc thêm ngoại lệ (file:hàm) có lý do:\n' + viPham.join('\n'));
});

test('mọi ngoại lệ còn đúng thực tế (cặp file:hàm có thật và hàm vẫn thuộc dải ≤299)', () => {
  const files = docDb();
  const { chu, cu } = quet(files);
  const thua = Object.keys(NGOAI_LE).filter((k) => {
    const [f, h] = k.split(':');
    const co = Object.keys(files).find((x) => khoaFile(x) === f);
    // ngoại lệ chờ #29: trên nhánh chưa có #29 hàm còn nằm ở 001–045 (chủ 282 chưa vào) — vẫn coi là đúng thực tế
    return !co || !tenHam(files[co]).has(h) || !chu.has(h);
  });
  assert.deepStrictEqual(thua, [], 'Ngoại lệ không còn cần / sai tên: ' + thua.join(', '));
  const thuaTam = Object.keys(NGOAI_LE_TAM).filter((k) => { const [f, h] = k.split(':'); const co = Object.keys(files).find((x) => khoaFile(x) === f); return !co || !tenHam(files[co]).has(h); });
  assert.deepStrictEqual(thuaTam, [], 'Ngoại lệ tạm không còn cần / sai tên: ' + thuaTam.join(', '));
});

test('dải 001–045 (chế độ BÁO CÁO): in hàm cũ bị file ≥300 viết lại, không làm đỏ', (t) => {
  const { baoCao } = quet(docDb());
  t.diagnostic(`hàm 001–045 bị file ≥300 viết lại: ${baoCao.length}`);
  if (process.env.IN_BAO_CAO) console.log(baoCao.join('\n'));
  assert.ok(Array.isArray(baoCao));
});

// ── Tự kiểm bộ quét: các ca giả lập Codex nêu PHẢI bị bắt ──
test('bộ quét bắt tên hàm trong ngoặc kép / không schema / chú thích chen giữa / biên 399 / file 350', () => {
  const sql = (ten, so) => 'create or replace function ' + ten + '(a int) returns int as $$ select ' + so + ' $$ language sql;';
  const goc = { '150_pkmax.sql': sql('public.duyet_luong', 1) };
  const them = (file, nd) => ({ ...goc, [file]: nd });
  const ca = [
    ['ngoặc kép + schema + chữ hoa', them('588_ai.sql', sql('"public"."Duyet_Luong"', 2))],
    ['không có schema', them('588_ai.sql', sql('duyet_luong', 2))],
    ['file 350', them('350_ai.sql', sql('public.duyet_luong ', 2).toUpperCase())],
    ['file 399 (biên trên dải đội AI)', them('399_ai.sql', sql('public.duyet_luong', 2))],
    ['chú thích chen giữa schema và tên', them('589_ai.sql', sql('public./*x*/duyet_luong', 2))],
    ['chú thích dòng chen giữa', them('589_ai.sql', 'create or replace function public. -- x\n duyet_luong(a int) returns int as $$ select 2 $$ language sql;')],
    ['định nghĩa giữa dòng "-- /*" và dòng "-- */"', them('589_ai.sql', '-- /*\n' + sql('public.duyet_luong', 2) + '\n-- */')],
    ["select '--'; create … cùng dòng", them('589_ai.sql', "select '--'; " + sql('public.duyet_luong', 2))],
    ['sau chú thích khối lồng nhau đã đóng', them('589_ai.sql', '/* a /* b */ c */ ' + sql('public.duyet_luong', 2))],
  ];
  for (const [ten, files] of ca) assert.strictEqual(quet(files).viPham.length, 1, 'ca "' + ten + '" phải bị bắt');
});

test('5 ca Codex (E-string, $ trong định danh, tag Unicode, tag dài, DO $$ … CREATE FUNCTION) phải bị bắt — cả bộ mới lẫn hợp hai bộ', () => {
  const dinhNghia = 'create or replace function public.duyet_luong(a int) returns int as $f$ select 2 $f$ language sql;';
  const tagDai = 'a'.repeat(100);
  const ca = [
    ['E-string có thoát \\\'', "select E'it\\'s'; " + dinhNghia],
    ['$$ trong định danh (x$$)', 'SELECT 1 AS x$$; ' + dinhNghia],
    ['$tag$ trong định danh (foo$tag$)', 'select foo$tag$; ' + dinhNghia],
    ['tag không phải ASCII', 'select $tên$ chuỗi $tên$; ' + dinhNghia],
    ['tag dài hơn 80 ký tự', 'select $' + tagDai + '$ chuỗi $' + tagDai + '$; ' + dinhNghia],
    ['định nghĩa trong DO $$ … $$', 'DO $$ BEGIN ' + dinhNghia.toUpperCase().replaceAll('$F$', '$f$') + ' END $$;'],
  ];
  for (const [ten, nd] of ca) {
    assert.ok(tenHamMoi(nd).has('duyet_luong'), 'bộ quét MỚI phải bắt ca "' + ten + '"');
    assert.strictEqual(quet({ '150_pkmax.sql': dinhNghia, '589_ai.sql': nd }).viPham.length, 1, 'hợp hai bộ phải bắt ca "' + ten + '"');
  }
});

test('chú thích khối lồng nhau không báo nhầm; hàm chỉ nằm trong chú thích / chuỗi không bị tính; ngoại lệ theo đúng cặp; 001–045 chỉ báo cáo', () => {
  const sql = (ten, so) => 'create or replace function ' + ten + '(a int) returns int as $$ select ' + so + ' $$ language sql;';
  const goc = { '150_pkmax.sql': sql('public.duyet_luong', 1) };
  // chú thích khối lồng nhau, không định nghĩa: không báo; định nghĩa nằm trong lồng nhau: bộ MỚI không tính (bộ cũ có thể báo dư — chấp nhận)
  assert.strictEqual(quet({ ...goc, '589_ai.sql': '/* a /* b */ c */ select 1;' }).viPham.length, 0, 'chú thích lồng nhau không có định nghĩa');
  assert.ok(!tenHamMoi('/* a /* b */ ' + sql('public.duyet_luong', 2) + ' */').has('duyet_luong'), 'bộ mới: định nghĩa trong chú thích khối lồng nhau không bị tính');
  // hàm chỉ nằm trong chú thích dòng / chuỗi
  assert.strictEqual(quet({ ...goc, '589_ai.sql': '-- ' + sql('public.duyet_luong', 2) + '\n' }).viPham.length, 0, 'tên hàm trong chú thích dòng không phải định nghĩa');
  assert.ok(!tenHamMoi("select 'x ' || ' create function public.duyet_luong(a int)';").has('duyet_luong'), 'bộ mới: tên hàm trong chuỗi thường không bị tính');
  // ngoại lệ chỉ áp theo ĐÚNG cặp (file, hàm)
  const khac = { '150_pkmax.sql': sql('public.ds_ban_ghi', 1), '399_khac.sql': sql('public.ds_ban_ghi', 2) };
  assert.strictEqual(quet(khac).viPham.length, 1, 'ngoại lệ theo cặp: ds_ban_ghi ở file không nằm trong danh sách phải bị bắt');
  // file 400+ là của pkmax-bit: viết lại hàm cũ của chính họ không phải vi phạm
  // file 400+ là của pkmax-bit: hàm CHỈ có ở 400+ — chính họ định nghĩa thì không bị luật; file 3xx viết lại hàm đó thì bị bắt
  const chiO4xx = { '412_pkmax.sql': sql('public.ham_chi_o_4xx', 1) };
  assert.strictEqual(quet(chiO4xx).viPham.length, 0, 'file 400+ của pkmax-bit không bị luật');
  assert.strictEqual(quet({ ...chiO4xx, '588_ai.sql': sql('public.ham_chi_o_4xx', 2) }).viPham.length, 1, 'file 3xx viết lại hàm do 400+ làm chủ cũng bị bắt');
  // ngoại lệ TẠM: chỉ hợp lệ trên nhánh riêng (không có chủ pkmax-bit) hoặc khi bản cuối là 400+ của pkmax-bit
  const ai352 = { '580_kenh_lead_va_the_ket_thuc.sql': sql('public.dat_nguoi_ban_ghi', 3) };
  assert.strictEqual(quet(ai352).viPham.length, 0, 'ngoại lệ tạm: nhánh riêng (không có định nghĩa pkmax-bit) hợp lệ');
  assert.strictEqual(quet({ '282_pkmax.sql': sql('public.dat_nguoi_ban_ghi', 2), ...ai352 }).viPham.length, 1, 'ngoại lệ tạm: cây có 282 làm chủ, 580 đè, KHÔNG có 4xx → phải đỏ');
  assert.strictEqual(quet({ '282_pkmax.sql': sql('public.dat_nguoi_ban_ghi', 2), ...ai352, '545_pkmax.sql': sql('public.dat_nguoi_ban_ghi', 4) }).viPham.length, 0, 'ngoại lệ tạm: bản cuối là 545 (400+) của pkmax-bit → hợp lệ');
  assert.strictEqual(quet({ '282_pkmax.sql': sql('public.dat_nguoi_ban_ghi', 2), '580_kenh_lead_va_the_ket_thuc.sql': sql('public.dat_nguoi_ban_ghi', 3), '545_pkmax.sql': sql('public.dat_nguoi_ban_ghi', 4), '590_ai.sql': sql('public.dat_nguoi_ban_ghi', 5) }).viPham.length, 1, 'ngoại lệ tạm chỉ che đúng cặp (580, dat_nguoi_ban_ghi): file 3xx khác (590) đè cùng hàm vẫn bị bắt');
  // hàm 001–045 chỉ báo cáo
  const cu = { '020_cu.sql': sql('public.ham_cu', 1), '588_ai.sql': sql('public.ham_cu', 2) };
  const r = quet(cu);
  assert.strictEqual(r.viPham.length, 0, 'hàm 001–045 không làm đỏ');
  assert.strictEqual(r.baoCao.length, 1, 'hàm 001–045 được báo cáo');
});
