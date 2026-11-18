// Kho hướng dẫn AI không được cũ dần: màn hình mới / nút bị đổi tên → test đỏ. Kèm kiểm tra tra từ khoá và che SĐT.
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { KHO, timHuongDan, manHinh } = require('../src/ai/huongDan');
const { che } = require('../src/ai/congCu');

const WEB = path.join(__dirname, '../../frontend/src');
const doc = (f) => fs.readFileSync(path.join(WEB, f), 'utf8');
function tatCaJsx(thu = WEB) {
  return fs.readdirSync(thu, { withFileTypes: true }).flatMap((f) => (f.isDirectory() ? tatCaJsx(path.join(thu, f.name))
    : /\.jsx?$/.test(f.name) ? [fs.readFileSync(path.join(thu, f.name), 'utf8')] : []));
}

test('mọi màn trong phanHe.js và App.jsx đều có mô tả trong kho', () => {
  const tuPhanHe = [...doc('lib/phanHe.js').matchAll(/(?:to|vao): '(\/[^'?`$]*)'/g)].map((m) => m[1]);
  const CONG_KHAI = ['/login', '/forgot-password', '/reset-password', '*'];
  const tuApp = [...doc('App.jsx').matchAll(/<Route path="([^"]+)"/g)].map((m) => m[1]).filter((p) => !CONG_KHAI.includes(p));
  assert.ok(tuPhanHe.length > 10 && tuApp.length > 10, 'đọc được đường dẫn');
  for (const p of new Set([...tuPhanHe, ...tuApp])) assert.ok(KHO.man_hinh[p], `Thiếu mô tả màn ${p} trong kien-thuc/huong-dan.json`);
});

test('mỗi việc trong kho trỏ tới màn có thật và nút có thật', () => {
  const ma = KHO.viec.map((v) => v.ma);
  assert.strictEqual(new Set(ma).size, ma.length, 'mã việc trùng');
  const nguon = tatCaJsx().join('\n');
  for (const v of KHO.viec) {
    assert.ok(v.viec && v.tu_khoa.length && v.buoc.length && v.menu, v.ma);
    assert.ok(manHinh(v.duong_dan), `${v.ma}: ${v.duong_dan} không phải màn nào`);
    if (v.nut) assert.ok(nguon.includes(`data-huong-dan="${v.nut}"`), `${v.ma}: không thấy data-huong-dan="${v.nut}" trong frontend`);
  }
});

test('tra từ khoá: có dấu hay không dấu đều ra đúng việc, câu lạc đề không ra gì', () => {
  const md = [{ ma: 'crm', ten: 'CRM' }, { ma: 'san_xuat', ten: 'Sản xuất' }];
  const dau = (q) => timHuongDan(q, md)[0];
  assert.strictEqual(dau('Xin nghỉ phép ở đâu?').ma, 'xin_nghi_phep');
  assert.strictEqual(dau('lam sao them nhan vien moi').ma, 'them_nhan_vien');
  assert.strictEqual(dau('xem phiếu lương tháng này').ma, 'phieu_luong');
  assert.strictEqual(dau('đổi mật khẩu thế nào').ma, 'doi_mat_khau');
  const crm = dau('tạo cơ hội CRM mới');
  assert.strictEqual(crm.duong_dan, '/modules/crm');
  assert.strictEqual(crm.quyen, 'crm.tao');
  assert.deepStrictEqual(timHuongDan('thời tiết hôm nay', md), []);
});

test('che số điện thoại, CCCD; không đụng ngày, mã, tiền', () => {
  assert.strictEqual(che('Gọi chị Lan 0912 345 678 hoặc +84912345678'), 'Gọi chị Lan [SĐT] hoặc [SĐT]');
  assert.strictEqual(che('CCCD 012345678901'), 'CCCD [số giấy tờ]');
  const giu = '{"han_chot":"2026-11-17","link":"/modules/crm?record=01234567-8901-4234-a567-426614174000","so":1024,"tien":"15.000.000"}';
  assert.strictEqual(che(giu), giu);
});
