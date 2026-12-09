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

test('câu hỏi hay gặp của bốn vai ra đúng việc (tên phần trong câu không lấn mục đúng)', () => {
  const md = [{ ma: 'crm', ten: 'CRM' }, { ma: 'san_xuat', ten: 'Sản xuất' }, { ma: 'ldvc', ten: 'Lắp đặt – Vận chuyển' }];
  const dau = (q) => timHuongDan(q, md)[0]?.ma;
  const CA = {
    'lùi deal về cột trước': 'lui_cot_ly_do', 'tạm dừng lệnh sản xuất': 'tam_dung_lenh', 'khách đòi xoá deal đã cọc': 'xoa_deal_con_tien',
    'đổi xưởng': 'doi_xuong_sx', 'đổi đơn vị lắp': 'doi_don_vi_lap', 'khách xin thêm hạng mục có tính tiền': 'ghi_phat_sinh',
    'cắt sai phải làm lại': 'don_lam_lai_hang_muc', 'gia hạn thẻ sản xuất': 'gia_han_the', 'phát sinh chưa xem': 'o_phat_sinh_lien_vai',
    'khách vắng giao không thành': 'giao_khong_thanh', 'báo sự cố công trình': 'bao_su_co',
    'ghi khoản thu': 'ghi_khoan_thu', 'xoá khoản thu ghi nhầm': 'dao_khoan_thu', 'huỷ hoá đơn đã đảo': 'huy_hoa_don', 'deal chốt chưa có hoá đơn': 'deal_chua_hoa_don',
  };
  for (const [q, ma] of Object.entries(CA)) assert.strictEqual(dau(q), ma, q);
});

test('hướng dẫn theo trang: đúng việc của trang, trang có tên riêng không nhận mẫu khớp nhầm, phần lấy từ đường dẫn', () => {
  const { huongDanTrang } = require('../src/ai/huongDan');
  const ma = (p) => huongDanTrang(p).viec.map((v) => v.ma);
  assert.ok(ma('/modules/crm/docs/abc').includes('ghi_khoan_thu'), 'trang hoá đơn có ghi khoản thu');
  assert.ok(ma('/modules/crm/debts').includes('cong_no_theo_deal'));
  assert.ok(!ma('/projects/deadlines').includes('chi_tiet_du_an'), '/projects/:deal không khớp nhầm /projects/deadlines');
  assert.ok(ma('/projects/deadlines').includes('trang_han_du_an'));
  const sx = huongDanTrang('/modules/san_xuat');
  assert.ok(sx.viec.some((v) => v.ma === 'tao_ban_ghi' && v.quyen === 'san_xuat.tao'), 'việc kiểu module lấy mã phần từ đường dẫn');
  assert.ok(sx.viec.every((v) => Array.isArray(v.buoc) && v.buoc.length), 'mỗi việc có bước');
  assert.deepStrictEqual(huongDanTrang('/khong-co').viec, []);
});

test('mọi trang có "Cách dùng trang này"; trang mẫu /modules/:ma điền đúng tên phần', () => {
  const { huongDanTrang } = require('../src/ai/huongDan');
  for (const [p, m] of Object.entries(KHO.man_hinh)) {
    assert.ok(Array.isArray(m.cach_dung) && m.cach_dung.length >= 1, `${p}: thiếu cach_dung`);
    for (const b of m.cach_dung) assert.ok(typeof b === 'string' && b.trim() && b.length <= 220, `${p}: bước rỗng hoặc quá dài`);
  }
  const sx = huongDanTrang('/modules/san_xuat/dashboard', 'Sản xuất').man;
  assert.ok(!/CRM/.test(`${sx.ten} ${sx.phan_he}`), 'tên trang Sản xuất không ghi CRM');
  assert.ok(!/\{ten\}|\{ma\}/.test(`${sx.mo_ta} ${sx.cach_dung.join(' ')}`), 'không còn chữ mẫu');
  assert.ok(sx.ten.includes('Sản xuất'));
});
