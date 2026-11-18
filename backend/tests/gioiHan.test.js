// Giới hạn đăng nhập đếm theo IP + email: dò một tài khoản bị chặn, người khác chung IP (sau proxy) vẫn đăng nhập được.
const test = require('node:test');
const assert = require('node:assert');
const app = require('../src/server');

test('đăng nhập: quá 20 lần cùng email → 429; email khác cùng IP vẫn qua', async (t) => {
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/api/auth/dang-nhap`;
  // thiếu mật khẩu → route trả 400 ngay, không gọi Supabase; bộ giới hạn vẫn đếm
  const gui = (email) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ email }) }).then((r) => r.status);
  for (let i = 0; i < 20; i++) assert.strictEqual(await gui('A@x.vn'), 400);
  assert.strictEqual(await gui(' a@x.vn '), 429, 'cùng email (khác hoa thường, khoảng trắng) bị chặn');
  assert.strictEqual(await gui('b@x.vn'), 400, 'email khác không bị chặn');
});
