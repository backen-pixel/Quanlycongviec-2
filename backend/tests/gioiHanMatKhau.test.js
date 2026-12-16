// T-447 NODE-2: limiter chỉ theo IP cho đăng nhập / kiểm mã, limiter cho đặt lại mật khẩu; đổi mật khẩu theo người dùng.
// Ngưỡng hạ xuống 3 bằng biến môi trường (đặt TRƯỚC khi nạp server) để test nhanh; mặc định trong mã không đổi.
process.env.GIOI_HAN_DANG_NHAP_IP = '3';
process.env.GIOI_HAN_KIEM_MA = '3';
process.env.GIOI_HAN_DAT_LAI_MAT_KHAU = '3';
const test = require('node:test');
const assert = require('node:assert');
const app = require('../src/server');
const authRouter = require('../src/routes/auth');

const khoiDong = (t) => { const may = app.listen(0); t.after(() => may.close()); return `http://127.0.0.1:${may.address().port}/api/auth`; };
const post = (url, body) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) }).then((r) => r.status);

test('đăng nhập: limiter chỉ theo IP chặn khi đổi email liên tục (limiter IP+email không bắt được)', async (t) => {
  const url = `${khoiDong(t)}/dang-nhap`;
  for (let i = 0; i < 3; i++) assert.strictEqual(await post(url, { email: `u${i}@x.vn` }), 400);
  assert.strictEqual(await post(url, { email: 'u99@x.vn' }), 429, 'email mới nhưng cùng IP vẫn bị chặn');
});

test('kiểm mã: quá ngưỡng theo IP → 429', async (t) => {
  const url = `${khoiDong(t)}/kiem-ma?ma=A`; // mã quá ngắn → trả sớm, không gọi CSDL
  for (let i = 0; i < 3; i++) assert.strictEqual((await fetch(url)).status, 200);
  assert.strictEqual((await fetch(url)).status, 429);
});

test('đặt lại mật khẩu bằng token: quá ngưỡng theo IP → 429', async (t) => {
  const url = `${khoiDong(t)}/dat-lai-mat-khau`;
  for (let i = 0; i < 3; i++) assert.strictEqual(await post(url, {}), 400);
  assert.strictEqual(await post(url, {}), 429);
});

test('đổi mật khẩu: canDangNhap rồi limiter đếm theo req.user.id (10 lần; người khác không chung bộ đếm)', async () => {
  const lop = authRouter.stack.find((l) => l.route?.path === '/doi-mat-khau' && l.route.methods.post);
  const [dau, gioiHan] = lop.route.stack;
  assert.strictEqual(dau.name, 'canDangNhap');
  assert.strictEqual(lop.route.stack.length, 3);
  const chay = (id) => new Promise((xong) => {
    const req = { user: { id }, ip: '1.2.3.4', app: { get: () => 1 }, headers: {}, method: 'POST' };
    const res = { statusCode: 200, headers: {}, setHeader() {}, getHeader() {}, set() { return this; }, status(c) { this.statusCode = c; return this; },
      send() { xong(this.statusCode); }, json() { xong(this.statusCode); }, end() { xong(this.statusCode); } };
    gioiHan.handle(req, res, () => xong(200));
  });
  for (let i = 0; i < 10; i++) assert.strictEqual(await chay('nguoi-a'), 200);
  assert.strictEqual(await chay('nguoi-a'), 429);
  assert.strictEqual(await chay('nguoi-b'), 200);
});
