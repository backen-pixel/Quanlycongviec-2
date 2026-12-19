// Gác mục lục đặc tả (docs/modules/README.md, pkmax-bit 18/12 "Sang Giai đoạn 4"): mỗi đặc tả có trong mục lục, có dòng
// "Trạng thái"; mục lục không trỏ file không có; mã tiêu chí "xong khi" (vd. QC-X3) không trùng, trỏ file test có thật,
// và mã ghi trong test phải có trong một đặc tả. Chỉ đọc tệp, không gọi CSDL.
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

const GOC = path.join(__dirname, '..', '..');
const MODULES = path.join(GOC, 'docs', 'modules');
const KHONG_PHAI_DAC_TA = new Set(['README.md', '_mau.md', 'cho-chot.md']);
const MA_TIEU_CHI = /\b([A-Z]{2,4}-X\d+)\b/;

const doc = (f) => fs.readFileSync(f, 'utf8');
const dacTa = fs.readdirSync(MODULES).filter((f) => f.endsWith('.md') && !KHONG_PHAI_DAC_TA.has(f));
const mucLuc = doc(path.join(MODULES, 'README.md'));
// Dòng mục lục: | `ten.md` | … ; có dấu ¹ = đặc tả còn ở nhánh máy khác, chưa có file ở nhánh này.
const dongMucLuc = [...mucLuc.matchAll(/^\| `([^`/]+\.md)`( ¹)? \|/gm)].map((m) => ({ ten: m[1], nhanhKhac: !!m[2] }));

function tepTrong(thuMuc, duoi) {
  const ra = [];
  for (const e of fs.readdirSync(thuMuc, { withFileTypes: true })) {
    const p = path.join(thuMuc, e.name);
    if (e.isDirectory()) { if (e.name !== 'node_modules') ra.push(...tepTrong(p, duoi)); } else if (e.name.endsWith(duoi)) ra.push(p);
  }
  return ra;
}

/** Bảng tiêu chí: dòng "| MÃ | …" trong mục "Kiểm chứng" của đặc tả. Trả [{ma, dong}]. */
function tieuChi(noiDung) {
  return noiDung.split(/\r?\n/).filter((d) => /^\| [A-Z]{2,4}-X\d+ \|/.test(d)).map((d) => ({ ma: d.match(MA_TIEU_CHI)[1], dong: d }));
}

test('mỗi đặc tả có trong mục lục và có dòng "Trạng thái" ở đầu file', () => {
  const coTen = new Set(dongMucLuc.map((d) => d.ten));
  for (const f of dacTa) {
    assert.ok(coTen.has(f), `${f} chưa có dòng trong docs/modules/README.md mục 3`);
    const dau = doc(path.join(MODULES, f)).split(/\r?\n/).slice(0, 8).join('\n');
    assert.match(dau, /Trạng thái/, `${f}: 8 dòng đầu chưa có "Trạng thái"`);
  }
});

test('mục lục không trỏ file không có (trừ dòng ¹ còn ở nhánh khác)', () => {
  assert.ok(dongMucLuc.length >= dacTa.length, 'không đọc được bảng mục lục');
  for (const d of dongMucLuc) {
    if (!d.nhanhKhac) assert.ok(fs.existsSync(path.join(MODULES, d.ten)), `mục lục có ${d.ten} nhưng không có file`);
  }
});

test('mã tiêu chí không trùng và trỏ file test có thật', () => {
  const daCo = new Map();
  for (const f of dacTa) {
    for (const { ma, dong } of tieuChi(doc(path.join(MODULES, f)))) {
      assert.ok(!daCo.has(ma), `${ma} trùng: ${daCo.get(ma)} và ${f}`);
      daCo.set(ma, f);
      for (const [, p] of dong.matchAll(/`((?:database\/tests|backend\/tests|frontend\/src)\/[^`]+)`/g)) {
        assert.ok(fs.existsSync(path.join(GOC, p)), `${f} ${ma} trỏ ${p} nhưng không có file`);
      }
    }
  }
});

test('mã tiêu chí ghi trong test phải có trong một đặc tả', () => {
  const daCo = new Set(dacTa.flatMap((f) => tieuChi(doc(path.join(MODULES, f))).map((t) => t.ma)));
  const tepTest = [
    ...tepTrong(path.join(GOC, 'database', 'tests'), '.sql'),
    ...tepTrong(path.join(GOC, 'backend', 'tests'), '.test.js'),
    ...tepTrong(path.join(GOC, 'frontend', 'src'), '.test.js'),
  ];
  for (const t of tepTest) {
    for (const [, ma] of doc(t).matchAll(/\[([A-Z]{2,4}-X\d+)\]/g)) {
      assert.ok(daCo.has(ma), `${path.relative(GOC, t)} ghi [${ma}] nhưng không đặc tả nào có mã này`);
    }
  }
});
